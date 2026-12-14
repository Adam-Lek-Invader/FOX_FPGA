import FPGA_sim
import numpy as np
import plotly.graph_objects as go
from multiprocessing import Manager
from scipy.optimize import differential_evolution
 
# PARAMS
SOL_DATA = ["sol3.csv", "sol4.csv", "sol5.csv"]
 
ADC_MAX_VAL = 3.3          # Maximum input voltage for the ADC
TARGET_FLARE_TIME = 2.0    # Desired detection time
TIME_BEFORE_FLARE_AS_GOOD = 0.5
FLARE_START = 1.0
NO_DETECTION_PENALTY = 1000  # Cost when no flare is detected
FIXED_POINT_MUL = 0.1
 
# Search ranges (same span as your grid search, but now continuous/integer)
FIFO_LEN_RANGE = (2, 128)          # integer
THRESHOLD_RANGE = (1.00000001, 1.5)  # continuous, searched in log-space
 
# Set to False if FPGA_sim.main() still returns the flare time without --plot.
# (Plotting 100s of times during optimization would be very slow.)
SIM_PLOT = False
 
# Every evaluation is logged here (only filled when workers=1)
history = []  # list of (fifo_len, threshold, cost)
 
 
def evaluate(fifo_len: int, threshold: float) -> float:
    """Total MSE over all solutions for one (FIFO_LEN, THRESHOLD) pair."""
    total = 0.0
    for sol_csv in SOL_DATA:
        argv = ["-csv", sol_csv,
                "-n", str(fifo_len),
                "-m", str(ADC_MAX_VAL),
                "-p", str(threshold),
                "-nov"]
        if SIM_PLOT:
            argv.append("--plot")

        # simulation
        fp_ret,sym_ret = FPGA_sim.main(argv=argv)

        # FIXED_POINT first so that mul will be fast
        if len(fp_ret) > 0:
            fp_before_flare = []
            fp_good_det = []
            total = 0.0
            for f_t in fp_ret:
                if f_t < FLARE_START:
                    fp_before_flare.append( f_t )
                elif TARGET_FLARE_TIME-TIME_BEFORE_FLARE_AS_GOOD <= f_t <= TARGET_FLARE_TIME:
                    fp_good_det.append( f_t )

            if len(fp_before_flare) > 0:
                for f_t in fp_before_flare:
                    total += (f_t - FLARE_START)**2
                for f_t in fp_good_det:
                    total -= abs( 1/(f_t-TARGET_FLARE_TIME) ) / len(fp_good_det)
        else:
            total += NO_DETECTION_PENALTY
        total *= FIXED_POINT_MUL

        # FLOATING_POINT
        if len(sym_ret) > 0:
            sym_before_flare = []
            sym_good_det = []
            total += (sym_ret[0] - TARGET_FLARE_TIME) ** 2
            for f_t in sym_ret:
                if f_t < FLARE_START:
                    sym_before_flare.append( f_t )
                elif TARGET_FLARE_TIME-TIME_BEFORE_FLARE_AS_GOOD <= f_t <= TARGET_FLARE_TIME:
                    sym_good_det.append( f_t )

            if len(sym_before_flare) > 0:
                for f_t in sym_before_flare:
                    total += (f_t - FLARE_START)**2
                for f_t in sym_good_det:
                    total -= abs( 1/(f_t-TARGET_FLARE_TIME) ) / len(sym_good_det)
        else:
            total += NO_DETECTION_PENALTY

    return total


class Objective:
    """Picklable objective that logs every evaluation into a shared list."""
    def __init__(self, shared_history):
        self.shared_history = shared_history

    def __call__(self, params):
        fifo_len = int(round(params[0]))
        threshold = float(np.exp(params[1]))
        cost = evaluate(fifo_len, threshold)
        self.shared_history.append((fifo_len, threshold, cost))
        return cost

'''
def objective(params):
    fifo_len = int(round(params[0]))        # discrete
    threshold = float(np.exp(params[1]))    # continuous, optimized as log(threshold)
    cost = evaluate(fifo_len, threshold)
    history.append((fifo_len, threshold, cost))
    return cost
'''
 
def main(argv=None):
    bounds = [
        FIFO_LEN_RANGE,
        (np.log(THRESHOLD_RANGE[0]), np.log(THRESHOLD_RANGE[1])),
    ]
    with Manager() as manager:
        shared = manager.list()

        result = differential_evolution(
            Objective(shared),
            bounds,
            integrality=[True, False],
            popsize=15,
            maxiter=50,
            tol=0,
            atol=0,
            mutation=(0.2, 0.1),
            recombination=0.3,
            seed=42,
            polish=False,
            disp=True,
            workers=6,
            updating="deferred",
        )

        history[:] = list(shared)   # copy out before the manager shuts down
 
    # Use the logged history if available (workers=1), else the final population
    if history:
        rows = history
    else:
        rows = [(int(round(p[0])), float(np.exp(p[1])), float(e))
                for p, e in zip(result.population, result.population_energies)]

    seen, top = set(), []
    for fifo_len, threshold, cost in sorted(rows, key=lambda r: r[2]):
        key = (fifo_len, round(threshold, 4))
        if key in seen:
            continue
        seen.add(key)
        top.append((fifo_len, threshold, cost))
        if len(top) == 5:
            break

    print(f"\nEvaluations: {result.nfev}")
    print(f"{'#':<3}{'FIFO_LEN':<10}{'THRESHOLD':<12}{'Total MSE':<12}")
    for rank, (fifo_len, threshold, cost) in enumerate(top, start=1):
        print(f"{rank:<3}{fifo_len:<10}{threshold:<12.6f}{cost:<12.6f}")

    best_fifo_len, best_threshold, _ = top[0]
 
    fifo, thr, cost = (np.array(c) for c in zip(*history))
 
    # 1) Where did the search look, and how good was each point?
    fig = go.Figure()
    fig.add_trace(go.Scatter(
        x=fifo, y=thr, mode="markers",
        marker=dict(color=cost, colorscale="Viridis", size=9,
                    colorbar=dict(title="MSE"), opacity=0.8),
        name="evaluated",
    ))
    fig.add_trace(go.Scatter(
        x=[best_fifo_len], y=[best_threshold], mode="markers",
        marker=dict(symbol="star", size=18, color="red"),
        name="best",
    ))
    fig.update_layout(
        title="Evolutionary search: evaluated points",
        xaxis_title="FIFO Len", yaxis_title="Threshold val",
        yaxis_type="log", template="plotly_white",
    )
    fig.show()
 
    # 2) Convergence
    fig2 = go.Figure(go.Scatter(y=np.minimum.accumulate(cost), mode="lines"))
    fig2.update_layout(
        title="Best MSE so far",
        xaxis_title="Evaluation #", yaxis_title="MSE",
        template="plotly_white",
    )
    fig2.show()
 
 
if __name__ == "__main__":
    main()
 