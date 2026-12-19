#---------------------------------------------------------------------------------
.SUFFIXES:
#---------------------------------------------------------------------------------

ifeq ($(strip $(DEVKITARM)),)
$(error "Please set DEVKITARM in your environment. export DEVKITARM=<path to>devkitARM")
endif

TOPDIR ?= $(CURDIR)
include $(DEVKITARM)/3ds_rules

#---------------------------------------------------------------------------------
# Rhythm4Lane is the name of the output
# build is the directory where object files & intermediate files will be placed
# . is a list of directories containing source code
# DATA is a list of directories containing data files
# INCLUDES is a list of directories containing header files
# GRAPHICS is a list of directories containing graphics files
# GFXBUILD is the directory where converted graphics files will be placed
#   If set to $(build), it will statically link in the converted
#   files as if they were data files.
#
# NO_SMDH: if set to anything, no SMDH file is generated.
# romfs is the directory which contains the RomFS, relative to the Makefile (Optional)
# APP_TITLE is the name of the app stored in the SMDH file (Optional)
# APP_DESCRIPTION is the description of the app stored in the SMDH file (Optional)
# APP_AUTHOR is the author of the app stored in the SMDH file (Optional)
# ICON is the filename of the icon (.png), relative to the project folder.
#   If not set, it attempts to use one of the following (in this order):
#     - <Project name>.png
#     - icon.png
#     - <libctru folder>/default_icon.png
#---------------------------------------------------------------------------------
Rhythm4Lane          :=        $(notdir $(CURDIR))
build               :=        build
.                :=        source
DATA                :=        data
INCLUDES        :=        include
GRAPHICS        :=        gfx
GFXBUILD        :=        $(build)
#ROMFS                :=        romfs
#GFXBUILD        :=        $(romfs)/gfx

#---------------------------------------------------------------------------------
# options for code generation
#---------------------------------------------------------------------------------
ARCH        :=        -march=armv6k -mtune=mpcore -mfloat-abi=hard -mtp=soft

CFLAGS        :=        -g -Wall -O2 -mword-relocations \
                        -ffunction-sections \
                        $(ARCH)

CFLAGS        +=        $(INCLUDE) -D__3DS__

CXXFLAGS        := $(CFLAGS) -fno-rtti -fno-exceptions -std=gnu++11

ASFLAGS        :=        -g $(ARCH)
LDFLAGS        =        -specs=3dsx.specs -g $(ARCH) -Wl,-Map,$(notdir $*.map)

-lcitro2d -lcitro3d -lctru -lm      := -lctru -lm

#---------------------------------------------------------------------------------
# list of directories containing libraries, this must be the top level containing
# include and lib
#---------------------------------------------------------------------------------
LIBDIRS        := $(CTRULIB)


#---------------------------------------------------------------------------------
# no real need to edit anything past this point unless you need to add additional
# rules for different file extensions
#---------------------------------------------------------------------------------
ifneq ($(build),$(notdir $(CURDIR)))
#---------------------------------------------------------------------------------

export OUTPUT        :=        $(CURDIR)/$(Rhythm4Lane)
export TOPDIR        :=        $(CURDIR)

export VPATH        :=        $(foreach dir,$(SOURCES),$(CURDIR)/$(dir)) \
                        $(foreach dir,$(GRAPHICS),$(CURDIR)/$(dir)) \
                        $(foreach dir,$(DATA),$(CURDIR)/$(dir))

export DEPSDIR        :=        $(CURDIR)/$(build)

CFILES                :=        $(foreach dir,$(.),$(notdir $(wildcard $(dir)/*.c)))
CPPFILES        :=        $(foreach dir,$(.),$(notdir $(wildcard $(dir)/*.cpp)))
SFILES                :=        $(foreach dir,$(.),$(notdir $(wildcard $(dir)/*.s)))
PICAFILES        :=        $(foreach dir,$(.),$(notdir $(wildcard $(dir)/*.v.pica)))
SHLISTFILES        :=        $(foreach dir,$(.),$(notdir $(wildcard $(dir)/*.shlist)))
GFXFILES        :=        $(foreach dir,$(GRAPHICS),$(notdir $(wildcard $(dir)/*.t3s)))
BINFILES        :=        $(foreach dir,$(DATA),$(notdir $(wildcard $(dir)/*.*)))

#---------------------------------------------------------------------------------
# use CXX for linking C++ projects, CC for standard C
#---------------------------------------------------------------------------------
ifeq ($(strip $(CPPFILES)),)
#---------------------------------------------------------------------------------
        export LD        :=        $(CC)
#---------------------------------------------------------------------------------
else
#---------------------------------------------------------------------------------
        export LD        :=        $(CXX)
#---------------------------------------------------------------------------------
endif
#---------------------------------------------------------------------------------

#---------------------------------------------------------------------------------
ifeq ($(GFXBUILD),$(build))
#---------------------------------------------------------------------------------
export T3XFILES :=  $(GFXFILES:.t3s=.t3x)
#---------------------------------------------------------------------------------
else
#---------------------------------------------------------------------------------
export ROMFS_T3XFILES        :=        $(patsubst %.t3s, $(GFXBUILD)/%.t3x, $(GFXFILES))
export T3XHFILES                :=        $(patsubst %.t3s, $(build)/%.h, $(GFXFILES))
#---------------------------------------------------------------------------------
endif
#---------------------------------------------------------------------------------

export OFILES_SOURCES         :=        $(CPPFILES:.cpp=.o) $(CFILES:.c=.o) $(SFILES:.s=.o)

export OFILES_BIN        :=        $(addsuffix .o,$(BINFILES)) \
                        $(PICAFILES:.v.pica=.shbin.o) $(SHLISTFILES:.shlist=.shbin.o) \
                        $(addsuffix .o,$(T3XFILES))

export OFILES := $(OFILES_BIN) $(OFILES_SOURCES)

export HFILES        :=        $(PICAFILES:.v.pica=_shbin.h) $(SHLISTFILES:.shlist=_shbin.h) \
                        $(addsuffix .h,$(subst .,_,$(BINFILES))) \
                        $(GFXFILES:.t3s=.h)

export INCLUDE        :=        $(foreach dir,$(INCLUDES),-I$(CURDIR)/$(dir)) \
                        $(foreach dir,$(LIBDIRS),-I$(dir)/include) \
                        -I$(CURDIR)/$(build)

export LIBPATHS        :=        $(foreach dir,$(LIBDIRS),-L$(dir)/lib)

export _3DSXDEPS        :=        $(if $(NO_SMDH),,$(OUTPUT).smdh)

ifeq ($(strip $(ICON)),)
        icons := $(wildcard *.png)
        ifneq (,$(findstring $(TARGET).png,$(icons)))
                export APP_ICON := $(TOPDIR)/$(Rhythm4Lane).png
        else
                ifneq (,$(findstring icon.png,$(icons)))
                        export APP_ICON := $(TOPDIR)/icon.png
                endif
        endif
else
        export APP_ICON := $(TOPDIR)/$(ICON)
endif

ifeq ($(strip $(NO_SMDH)),)
        export _3DSXFLAGS += --smdh=$(CURDIR)/$(Rhythm4Lane).smdh
endif

ifneq ($(romfs),)
        export _3DSXFLAGS += --romfs=$(CURDIR)/$(romfs)
endif

.PHONY: all clean

#---------------------------------------------------------------------------------
all: $(build) $(GFXBUILD) $(DEPSDIR) $(ROMFS_T3XFILES) $(T3XHFILES)
        @$(MAKE) --no-print-directory -C $(build) -f $(CURDIR)/Makefile

$(build):
        @mkdir -p $@

ifneq ($(GFXBUILD),$(build))
$(GFXBUILD):
        @mkdir -p $@
endif

ifneq ($(DEPSDIR),$(build))
$(DEPSDIR):
        @mkdir -p $@
endif

#---------------------------------------------------------------------------------
clean:
        @echo clean ...
        @rm -fr $(build) $(Rhythm4Lane).3dsx $(OUTPUT).smdh $(Rhythm4Lane).elf $(GFXBUILD)

#---------------------------------------------------------------------------------
$(GFXBUILD)/%.t3x        $(build)/%.h        :        %.t3s
#---------------------------------------------------------------------------------
        @echo $(notdir $<)
        @tex3ds -i $< -H $(build)/$*.h -d $(DEPSDIR)/$*.d -o $(GFXBUILD)/$*.t3x

#---------------------------------------------------------------------------------
else

#---------------------------------------------------------------------------------
# main targets
#---------------------------------------------------------------------------------
$(OUTPUT).3dsx        :        $(OUTPUT).elf $(_3DSXDEPS)

$(OFILES_SOURCES) : $(HFILES)

$(OUTPUT).elf        :        $(OFILES)

#---------------------------------------------------------------------------------
# you need a rule like this for each extension you use as binary data
#---------------------------------------------------------------------------------
%.bin.o        %_bin.h :        %.bin
#---------------------------------------------------------------------------------
        @echo $(notdir $<)
        @$(bin2o)

#---------------------------------------------------------------------------------
.PRECIOUS        :        %.t3x %.shbin
#---------------------------------------------------------------------------------
%.t3x.o        %_t3x.h :        %.t3x
#---------------------------------------------------------------------------------
        $(SILENTMSG) $(notdir $<)
        $(bin2o)

#---------------------------------------------------------------------------------
%.shbin.o %_shbin.h : %.shbin
#---------------------------------------------------------------------------------
        $(SILENTMSG) $(notdir $<)
        $(bin2o)

-include $(DEPSDIR)/*.d

#---------------------------------------------------------------------------------------
endif
#---------------------------------------------------------------------------------------
