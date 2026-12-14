# 2026-10-21T13:12:58.889719700
import vitis

client = vitis.create_client()
client.set_workspace(path="FOX_FPGA")

comp = client.create_hls_component(name = "softCPU_platform",platform = "$COMPONENT_LOCATION/../softCPU_wrapper.xsa",cfg_file = ["hls_config.cfg"],template = "empty_hls_component")

client.delete_component(name="softCPU_platform")

client.delete_component(name="componentName")

vitis.dispose()

