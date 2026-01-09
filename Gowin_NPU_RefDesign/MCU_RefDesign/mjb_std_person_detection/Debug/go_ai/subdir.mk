################################################################################
# Automatically-generated file. Do not edit!
################################################################################

# Add inputs and outputs from these tool invocations to the build variables 
C_SRCS += \
../go_ai/bring_up.c \
../go_ai/command_responder.c \
../go_ai/helper.c \
../go_ai/main.c 

OBJS += \
./go_ai/bring_up.o \
./go_ai/command_responder.o \
./go_ai/helper.o \
./go_ai/main.o 

C_DEPS += \
./go_ai/bring_up.d \
./go_ai/command_responder.d \
./go_ai/helper.d \
./go_ai/main.d 


# Each subdirectory must supply rules for building sources it contributes
go_ai/%.o: ../go_ai/%.c
	@echo 'Building file: $<'
	@echo 'Invoking: GNU ARM Cross C Compiler'
	arm-none-eabi-gcc -mcpu=cortex-m1 -mthumb -O0 -fmessage-length=0 -fsigned-char -ffunction-sections -fdata-sections -I"D:\GMD\workspace\mjb_std_person_detection\empu_m1" -I"D:\GMD\workspace\mjb_std_person_detection\go_ai" -std=gnu11 -MMD -MP -MF"$(@:%.o=%.d)" -MT"$(@)" -c -o "$@" "$<"
	@echo 'Finished building: $<'
	@echo ' '


