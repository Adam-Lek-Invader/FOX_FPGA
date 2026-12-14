import argparse
from fixedpoint import FixedPoint
import numpy as np
import plotly.graph_objects as go

import ADC_module 
from load_data_from_csv import load_data_from_csv
import FIXED_POINT_CALC as FPC

# =================================
# Simulation configuration
# =================================

ADC_PERIOD_S = 1.3e-3 * 64 # 1.3 ms

ADC_RES = 12    # 12b resolution
FIFO_WIDTH = 23 # bit width of the FIFO accumulator (same as WIN_WIDTH)
SUM_WITH_DELAY_WIDTH = 26 # bit width of the SumWithDelay accumulator
flare_detect_threshold = 1.05


def main(argv=None):
    # parser
    parser = argparse.ArgumentParser(description="FPGA Simulation")
    parser.add_argument("-csv","--csv_file",type=str,default="sol1.csv",help="name of .csv with irradiance data (default: sol1.csv)")
    parser.add_argument("-n","--fifoN",type=int,default=3,help="Length of FIFO to store the last N samples (default: 3)")
    parser.add_argument("-m","--adcMaxVal",type=float,default=3.3, help="ADC maximum input voltage (default: 3.3V)")
    parser.add_argument("-p","--percentageRise",type=float,default=1.03, help="Percentage of rise that will trigger flare detection")
    parser.add_argument("--plot",action="store_true", help="Plot enable")
    parser.add_argument("-v","--variance",type=float,default=0.001,help="variance of the noise to be added to the ADC input")
    parser.add_argument("-nov","--no_verbose",action="store_true")
    args = parser.parse_args(argv)

    # Load irradiance data from CSV
    timeVec, irradiance_data = load_data_from_csv(args.csv_file)

    # prepare objects
    adc = ADC_module.ADC_module(bits=ADC_RES, max_value=args.adcMaxVal)
    #if args.plot:
    #    adc.plot(timeVec, irradiance_data)

    time_s = timeVec[0]  # start time

    # FIFO initialization
    QuietSun = adc.vol2bits( np.interp(0.0, timeVec, irradiance_data) )
    fp_fifo = [FixedPoint( QuietSun , signed=False, m=FPC.ADC_N, n=0, str_base=2, overflow_alert="warning", overflow = "clamp", rounding="nearest") for _ in range(args.fifoN)]
    sym_fifo = [irradiance_data[0] for _ in range(args.fifoN)]

    # MovingSum initialization
    fifo_sum0 = QuietSun*args.fifoN
    fp_MovingSum = FixedPoint( fifo_sum0 , signed=False, m=FPC.MovSum_Adder(FPC.ADC_N, args.fifoN)[2]-1, n=0, str_base=2, overflow_alert="warning", overflow = "clamp", rounding="nearest")
    fp_MovingSum_delay = FixedPoint(fp_MovingSum)
    sym_MovingSum = irradiance_data[0]*args.fifoN
    sym_MovingSum_delay = sym_MovingSum

    # for plots
    if args.plot:
        plot_time = []
        plot_sym_adc = []
        #plot_fp_adc = []
    plot_fp_flare_time = []
    plot_sym_flare_time = []

    # detection threshold
    fp_flare_detect_threshold = FPC.RiseDetect_Threshold(FPC.ADC_N, args.fifoN, FPC.DETECT_FLARE_FRAC, args.percentageRise)

    while time_s < timeVec[-1]:
        # current ADC sample
        cur_voltage = np.interp(time_s, timeVec, irradiance_data) + np.random.normal(0, args.variance)
        cur_adc_read = adc.vol2bits(cur_voltage)    # in bits

        # plot
        if args.plot:
            plot_time.append(time_s)
            #plot_fp_adc.append(cur_adc_read)
            plot_sym_adc.append(cur_voltage)

        # FIFO and Moving Sum update
        fp_MovingSum_delay = FixedPoint(fp_MovingSum)
        sym_MovingSum_delay = sym_MovingSum

        fp_MovingSum -= fp_fifo[-1] # needs to be done before updating the FIFO
        fp_fifo[1:] = fp_fifo[:-1]  # shift left
        fp_fifo[0] = cur_adc_read
        sym_MovingSum -= sym_fifo[-1] # needs to be done before updating the FIFO
        sym_fifo[1:] = sym_fifo[:-1]  # shift left
        sym_fifo[0] = cur_voltage
        
        fp_MovingSum += cur_adc_read
        sym_MovingSum += cur_voltage

        #if time_s > args.fifoN * ADC_PERIOD_S:  # wait for the FIFO to fill up
        # comparator for flare detection (the if is due to lack of calibration state)
        if fp_MovingSum > fp_flare_detect_threshold*fp_MovingSum_delay:
            if args.no_verbose == False:
                print(f"FIXED-POINT Flare detected at time {time_s:.6f}s with difference {float(fp_MovingSum)/float(fp_MovingSum_delay)} bits")
            plot_fp_flare_time.append(time_s)

        sym_diff = sym_MovingSum/sym_MovingSum_delay
        if sym_diff > args.percentageRise:
            if args.no_verbose == False:
                print(f"FLOATING-POINT Flare detected at time {time_s:.6f}s with difference {sym_diff:.6f} V")
            plot_sym_flare_time.append(time_s)

        
        
        # forward the ADC time
        time_s += ADC_PERIOD_S
        if args.no_verbose == False:
            if time_s%1.0 < ADC_PERIOD_S:  # print every 1s
                print(f"Time: {time_s:.6f}s, ADC reading: {cur_adc_read}, Voltage: {cur_voltage:.6f} [V]")

    # plotting
    # Create figure
    if args.plot:
        plot_fp_flare_detect_val = []
        plot_sym_flare_detect_val = []
        for t in plot_fp_flare_time:
            idx = plot_time.index(t)
            plot_fp_flare_detect_val.append( plot_sym_adc[idx] )
        for t in plot_sym_flare_time:
            idx = plot_time.index(t)
            plot_sym_flare_detect_val.append( plot_sym_adc[idx] )
                

        fig = go.Figure()

        # Main curve
        fig.add_trace(go.Scatter(
            x=plot_time,
            y=plot_sym_adc,
            mode='lines',
            name='irradiance',
            line=dict(width=2)
        ))

        # Marker 0
        fig.add_trace(go.Scatter(
            x=plot_fp_flare_time,
            y=plot_fp_flare_detect_val,
            mode='markers',
            name='Fixed-point detect',
            marker=dict(size=12, symbol='circle')
        ))

        # Marker 1
        fig.add_trace(go.Scatter(
            x=plot_sym_flare_time,
            y=plot_sym_flare_detect_val,
            mode='markers',
            name='Floating-point detect',
            marker=dict(size=12, symbol='cross')
        ))

        # Layout
        fig.update_layout(
            title=f'Detection of solar flare {args.csv_file} FIFO_len = {args.fifoN}, threshold = {args.percentageRise}',
            xaxis_title='Time',
            yaxis_title='Irradiance',
            template='plotly_white',
            hovermode='x unified'
        )

        fig.show()

    return plot_fp_flare_time, plot_sym_flare_time

if __name__ == "__main__":
    main()