# 2026-10-22T13:52:19.848898900
import vitis

client = vitis.create_client()
client.set_workspace(path="FOX_FPGA")

comp = client.create_hls_component(name = "hls_component",platform = "$COMPONENT_LOCATION/../softCPU_wrapper.xsa",cfg_file = ["hls_config.cfg"],template = "empty_hls_component")

