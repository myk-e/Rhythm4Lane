include $(DEVKITPRO)/devkitARM/base_rules

TARGET := Rhythm4Lane
BUILD := build

SOURCES := .
DATA :=
INCLUDES :=

ROMFS := romfs

ARCH := -march=armv6k -mtune=mpcore -mfloat-abi=hard -mtp=soft

CFLAGS := -g -Wall -O2 -mword-relocations \
          -ffunction-sections $(ARCH)

CXXFLAGS := $(CFLAGS) -fno-rtti -fno-exceptions

ASFLAGS := -g $(ARCH)

LDFLAGS := -specs=3dsx.specs -g $(ARCH)

LIBS := -lcitro2d -lcitro3d -lctru -lm

include $(DEVKITPRO)/3ds_rules
