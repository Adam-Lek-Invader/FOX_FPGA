# 2026-10-22T18:57:57.835707700
import vitis

client = vitis.create_client()
client.set_workspace(path="FOX_FPGA")

platform = client.create_platform_component(name = "platform_softCPU",hw_design = "$COMPONENT_LOCATION/../softCPU_wrapper.xsa",os = "standalone",cpu = "microblaze_riscv_0",domain_name = "standalone_microblaze_riscv_0",compiler = "gcc")

platform = client.get_component(name="platform_softCPU")
status = platform.build()

vitis.dispose()

