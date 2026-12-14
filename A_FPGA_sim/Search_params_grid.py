import FPGA_sim
import numpy as np
import plotly.graph_objects as go

# PARAMS
SOL_DATA = ["sol3.csv", "sol4.csv", "sol5.csv"]

ADC_MAX_VAL = 3.3 # Maximum input voltage for the ADC
FIFO_LEN_VEC = [3, 6, 9, 12] # Length of FIFO to store the last N samples
THRESHOLD_VEC = np.logspace(np.log10(1.00001), np.log10(1.4), 10) # Threshold for flare detection

def main(argv=None):
    sol_flare_times = np.zeros(shape=( len(FIFO_LEN_VEC), len(THRESHOLD_VEC)))

    for j,fifo_len in enumerate(FIFO_LEN_VEC):
        for i,threshold in enumerate(THRESHOLD_VEC):
            for i_sol, sol_csv in enumerate(SOL_DATA):
                ret = FPGA_sim.main(argv=["-csv",sol_csv,"-n",str(fifo_len),"-m",str(ADC_MAX_VAL),"-p",str(threshold),"--plot"])
                if len(ret) > 0:
                    mse = (ret[0] - 2.0)**2
                    sol_flare_times[j,i] += mse
                else:
                    sol_flare_times[j,i] += 10

    fig = go.Figure(data=go.Heatmap(
    x=FIFO_LEN_VEC,
    y=THRESHOLD_VEC,
    z=sol_flare_times,
    colorscale='Viridis',
    colorbar=dict(title='MSE')
    ))

    fig.update_layout(
        title='Grid Search Results of detection params',
        xaxis_title='FIFO Len',
        yaxis_title='Threshold val',
        template='plotly_white'
    )

    fig.show()



if __name__ == "__main__":
    main()



