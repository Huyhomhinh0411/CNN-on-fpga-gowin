################################################################################
# Automatically-generated file. Do not edit!
################################################################################

# Add inputs and outputs from these tool invocations to the build variables 
C_SRCS += \
../empu_m1/GOWIN_M1_gpio.c \
../empu_m1/GOWIN_M1_i2c.c \
../empu_m1/GOWIN_M1_uart.c \
../empu_m1/system_GOWIN_M1.c 

S_UPPER_SRCS += \
../empu_m1/startup_GOWIN_M1.S 

OBJS += \
./empu_m1/GOWIN_M1_gpio.o \
./empu_m1/GOWIN_M1_i2c.o \
./empu_m1/GOWIN_M1_uart.o \
./empu_m1/startup_GOWIN_M1.o \
./empu_m1/system_GOWIN_M1.o 

S_UPPER_DEPS += \
./empu_m1/startup_GOWIN_M1.d 

C_DEPS += \
./empu_m1/GOWIN_M1_gpio.d \
./empu_m1/GOWIN_M1_i2c.d \
./empu_m1/GOWIN_M1_uart.d \
./empu_m1/system_GOWIN_M1.d 


# Each subdirectory must supply rules for building sources it contributes
empu_m1/%.o: ../empu_m1/%.c
	@echo 'Building file: $<'
	@echo 'Invoking: GNU ARM Cross C Compiler'
	arm-none-eabi-gcc -mcpu=cortex-m1 -mthumb -O0 -fmessage-length=0 -fsigned-char -ffunction-sections -fdata-sections -I"D:\GMD\workspace\mjb_std_person_detection\empu_m1" -I"D:\GMD\workspace\mjb_std_person_detection\go_ai" -std=gnu11 -MMD -MP -MF"$(@:%.o=%.d)" -MT"$(@)" -c -o "$@" "$<"
	@echo 'Finished building: $<'
	@echo ' '

empu_m1/%.o: ../empu_m1/%.S
	@echo 'Building file: $<'
	@echo 'Invoking: GNU ARM Cross Assembler'
	arm-none-eabi-gcc -mcpu=cortex-m1 -mthumb -O0 -fmessage-length=0 -fsigned-char -ffunction-sections -fdata-sections -x assembler-with-cpp -D__STARTUP_CLEAR_BSS -MMD -MP -MF"$(@:%.o=%.d)" -MT"$(@)" -c -o "$@" "$<"
	@echo 'Finished building: $<'
	@echo ' '


