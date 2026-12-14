from math import ceil

from fixedpoint import FixedPoint
import numpy as np

FIFO_LEN = 3
DETECT_FLARE_FRAC = 10
DETECT_FLARE_THRESH = 1.03

ADC_READINGS_FUSION_upper_comp_bound = 1.1
ADC_READINGS_FUSION_bound_frac_bits = 8

# ADC Readings Fusion data
ADC_Reading_Fusion_inp_data = "653,653,653" #Hex
ADC_Reading_Fusion_upper_bound = "06f76e,06f76e,06f76e" #Hex
ADC_Reading_Fusion_lower_bound = "5c18b,5c18b,5c18b" #Hex
ADC_Reading_Fusion_frac_bits = 8

'''
comp_good[0] <= (w_adc_lower_bound[0][MUL_LOW_P_N-1:MUL_LOW_P_N-13] <= ADC_read_buff[1]) 
                    && (ADC_read_buff[1] <= w_adc_upper_bound[0][MUL_UPP_P_N-1:MUL_UPP_P_N-13]);
                comp_good[1] <= (w_adc_lower_bound[1][MUL_LOW_P_N-1:MUL_LOW_P_N-13] <= ADC_read_buff[2]) 
                    && (ADC_read_buff[2] <= w_adc_upper_bound[1][MUL_UPP_P_N-1:MUL_UPP_P_N-13]);
                comp_good[2] <= (w_adc_lower_bound[2][MUL_LOW_P_N-1:MUL_LOW_P_N-13] <= ADC_read_buff[0]) 
                    && (ADC_read_buff[0] <= w_adc_upper_bound[2][MUL_UPP_P_N-1:MUL_UPP_P_N-13]);'''

# constants Artix-7 specific
ADC_N = 12

def MovSum_Adder(ADC_N, FIFO_LEN):
    A = 12
    B = ADC_N + FIFO_LEN + 1   # accumulator of Moving Sum width + 1 bit for overflow
    S = B
    return A, B, S

def MovSum_Subtracter(ADC_N, FIFO_LEN):
    A = 12
    B = ADC_N + FIFO_LEN + 1   # accumulator of Moving Sum width + 1 bit for overflow
    S = B + 1  # +1 bit for negtive result
    return A, B, S

def RiseDetect_Divider(ADC_N, FIFO_LEN, DETECT_FLARE_FRAC):
    A = ADC_N + FIFO_LEN   # accumulator of Moving Sum width
    B = A
    S = A + DETECT_FLARE_FRAC
    return A, B, S

def RiseDetect_Threshold(ADC_N, FIFO_LEN, DETECT_FLARE_FRAC, DETECT_FLARE_THRESH):
    rise_change_thresh = FixedPoint(DETECT_FLARE_THRESH, signed=False, m=ADC_N+FIFO_LEN, n=DETECT_FLARE_FRAC, str_base=2, overflow_alert="warning", overflow = "clamp", rounding="nearest")
    return rise_change_thresh

def ADCReadingsFusion(ADC_N, ADC_READINGS_FUSION_upper_comp_bound, ADC_READINGS_FUSION_bound_frac_bits):
    # DiodeReadingsFusion_mult_upperBound
    A = ADC_N
    Const_B_upper = FixedPoint(ADC_READINGS_FUSION_upper_comp_bound, signed=False, m=1, n=ADC_READINGS_FUSION_bound_frac_bits, str_base=10)
    Const_B_lower = FixedPoint(1/ADC_READINGS_FUSION_upper_comp_bound, signed=False, m=1, n=ADC_READINGS_FUSION_bound_frac_bits, str_base=10)
    P_lower = ADC_N + ceil( np.log2( int( str(Const_B_lower) ) ) )
    P_upper = ADC_N + ceil( np.log2( int( str(Const_B_upper) ) ) )
    real_upper_bound, real_lower_bound = ( float(Const_B_upper), float(Const_B_lower) )
    return A, Const_B_upper, Const_B_lower, P_lower, P_upper, real_upper_bound, real_lower_bound

def adc_fusion_data_parser_to_fp(vals:str, lows:str, highs:str, lows_bits:int, highs_bits:int, val_bits=12 ):
    '''
    data should be in <hex>,<hex>,<hex>
    returns fixed-point representations
    '''
    vals_vec = vals.split(',')
    lows_vec = lows.split(',')
    highs_vec = highs.split(',')
    fp_vals = [FixedPoint(int(vals_vec[i],16), signed=False, m=val_bits) for i in range(3)]
    fp_lows = [FixedPoint(int(lows_vec[i],16), signed=False, m=lows_bits) for i in range(3)]
    fp_highs = [FixedPoint(int(highs_vec[i],16), signed=False, m=highs_bits) for i in range(3)]
    return (fp_vals, fp_lows, fp_highs)

def compareBounds(val, lower, upper, frac_bits, val_bits=12):
    def compare_ge(le_val:str, ge_val:str)->bool:
        '''
        checks if values are greater or equal 
        vals are in binaray strings that must have equal lengths
        '''
        if len(le_val) != len(ge_val):
            raise ValueError
        for bit_le,bit_ge in zip(le_val, ge_val):
            if int(bit_ge) == int(bit_le):
                continue
            elif int(bit_ge) > int(bit_le):
                return True
            else:
                return False

    def get_bin_str(fp_obj)->str:
        bin_str = bin(int( fp_obj ))[2:]
        for _ in range(fp_obj.m - len(bin_str)):
            bin_str = '0' + bin_str
        return bin_str

    comp_low_bound = compare_ge(
        le_val = get_bin_str(lower)[:-frac_bits],
        ge_val = get_bin_str(val)
    )
    comp_upp_bound = compare_ge(
        le_val = "0" + get_bin_str(val),
        ge_val = get_bin_str(upper)[:-frac_bits]
    )
    return ( comp_low_bound and comp_upp_bound, comp_low_bound, comp_upp_bound )




def main():
    # DiodeReadingsFusion
    print("==============================================")
    print("DiodeReadingsFusion : mul_upper, mul_lower, divider")
    A, Const_B_upper, Const_B_lower, P_lower, P_upper, real_upper_bound, real_lower_bound = ADCReadingsFusion(ADC_N, ADC_READINGS_FUSION_upper_comp_bound, ADC_READINGS_FUSION_bound_frac_bits)
    print(f"mult_upperBound: A={A}, Const B Val={Const_B_upper}, P={P_upper}, real upper={real_upper_bound}, Turn on: CE and check pipelining")
    print(f"mult_lowerBound: A={A}, Const B Val={Const_B_lower}, P={P_lower}, real lower={real_lower_bound}, Turn on: CE and check pipelining")
    print(f"divider: DIVIDEND_N={14}, DIVISOR_N={2}, unsigned")
    (fp_vals, fp_lows, fp_highs) = adc_fusion_data_parser_to_fp(ADC_Reading_Fusion_inp_data, ADC_Reading_Fusion_lower_bound, ADC_Reading_Fusion_upper_bound, P_lower, P_upper)
    print(compareBounds(fp_vals[0], fp_lows[1], fp_highs[1], ADC_Reading_Fusion_frac_bits))
    print(compareBounds(fp_vals[1], fp_lows[2], fp_highs[2], ADC_Reading_Fusion_frac_bits))
    print(compareBounds(fp_vals[2], fp_lows[0], fp_highs[0], ADC_Reading_Fusion_frac_bits))

    # Moving Sum : adder, subtracter, FIFO
    print("==============================================")
    print("Moving Sum : adder, subtracter, FIFO")
    mov_sum_add = MovSum_Adder(ADC_N, FIFO_LEN)
    mov_sum_sub = MovSum_Subtracter(ADC_N, FIFO_LEN)
    print(f"Adder: A={mov_sum_add[0]}, B={mov_sum_add[1]}, S={mov_sum_add[2]}")
    print(f"Subtracter: A={mov_sum_sub[0]}, B={mov_sum_sub[1]}, S={mov_sum_sub[2]}")
    print("FIFO len = adder latency")

    # Rise Detection : divider
    print("==============================================")
    print("Rise Detection : divider")
    rise_detect_div = RiseDetect_Divider(ADC_N, FIFO_LEN, DETECT_FLARE_FRAC)
    print(f"Divider: A={rise_detect_div[0]}, B={rise_detect_div[1]}, S={rise_detect_div[2]}")

    # Rise-change threshold, represented as a fixed-point binary value
    rise_change_thresh = RiseDetect_Threshold(
        ADC_N,
        FIFO_LEN,
        DETECT_FLARE_FRAC,
        DETECT_FLARE_THRESH,
    )
    print(f"Threshold: {rise_change_thresh}")



if __name__ == "__main__":
    main()

