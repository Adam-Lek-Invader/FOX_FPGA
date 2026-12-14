import numpy as np
import plotly.graph_objects as go
from plotly.subplots import make_subplots
from fixedpoint import FixedPoint

class ADC_module:
    def __init__(self, bits, max_value):
        """
        Simulates an ADC using uniform quantization.

        Parameters
        ----------
        data : list or np.ndarray
            Input analog signal (1D).
        bits : int
            ADC resolution in bits.
        time : list or np.ndarray
            Time vector.
        max_value : float
            Maximum analog input voltage.
        plot : bool
            Enables/disables Plotly visualization.

        Returns
        -------
        adc_codes : list
            ADC digital codes represented as FixedPoint objects.
        adc_voltages : np.ndarray
            ADC output voltages.
        """
        self.bits = bits
        self.max_value = max_value
        self.levels = 2**bits
        self.step_size = max_value / (self.levels - 1)


    def vol2bits(self, analog_vol:float):
        bits = FixedPoint(
            analog_vol / self.step_size,
            signed=False,
            m=self.bits,
            n=0,
            str_base=2,
            overflow_alert="warning",
            overflow = "clamp",
            rounding="nearest"
        )
        return bits


    def plot(self, timeVec, data):
        data = np.asarray(data, dtype=float)
        timeVec = np.asarray(timeVec, dtype=float)
        if data.ndim != 1 or timeVec.ndim != 1:
            raise ValueError("Input data and time must be 1D arrays.")
        if len(data) != len(timeVec):
            raise ValueError("Data and time must have the same length.")

        codes = [self.vol2bits(v) for v in data]
        adc_voltages = np.array([int(c) * self.step_size for c in codes])

        fig = go.Figure()
        fig.add_hrect(
            y0=0, y1=self.max_value,
            fillcolor="LightSkyBlue", opacity=0.2,
            line_width=0, layer="below",
            annotation_text=f"ADC range: 0 to {self.max_value} V",
            annotation_position="top left",
        )
        fig.add_trace(go.Scatter(x=timeVec, y=data, mode="lines", name="Original"))
        #fig.add_trace(go.Scatter(x=timeVec, y=adc_voltages, mode="lines",
        #                         name="ADC output", line=dict(shape="hv")))
        fig.update_layout(
            title=f"ADC Quantization | {self.bits} bits | LSB = {self.step_size:.6f} V",
            xaxis_title="Time [s]",
            yaxis_title="Voltage [V]",
            template="plotly_white", height=500,
        )
        fig.show()
        return codes, adc_voltages