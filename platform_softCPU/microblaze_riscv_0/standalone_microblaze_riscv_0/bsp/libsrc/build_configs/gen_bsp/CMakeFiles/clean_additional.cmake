# Additional clean files
cmake_minimum_required(VERSION 3.16)

if("${CONFIG}" STREQUAL "" OR "${CONFIG}" STREQUAL "")
  file(REMOVE_RECURSE
  "G:\\KODY\\Verilog\\FOX_FPGA\\platform_softCPU\\microblaze_riscv_0\\standalone_microblaze_riscv_0\\bsp\\include\\sleep.h"
  "G:\\KODY\\Verilog\\FOX_FPGA\\platform_softCPU\\microblaze_riscv_0\\standalone_microblaze_riscv_0\\bsp\\include\\xiltimer.h"
  "G:\\KODY\\Verilog\\FOX_FPGA\\platform_softCPU\\microblaze_riscv_0\\standalone_microblaze_riscv_0\\bsp\\include\\xtimer_config.h"
  "G:\\KODY\\Verilog\\FOX_FPGA\\platform_softCPU\\microblaze_riscv_0\\standalone_microblaze_riscv_0\\bsp\\lib\\libxiltimer.a"
  )
endif()
