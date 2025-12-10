ARCHS = arm64 arm64e
DEBUG = 0
FINALPACKAGE = 1
FOR_RELEASE = 1
IGNORE_WARNINGS = 1
GO_EASY_ON_ME = 1

# THEOS_DEVICE_IP = 10.229.19.52
# THEOS_DEVICE_PORT = 22

TARGET := iphone:clang:latest:17.5

ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
    THEOS_PACKAGE_DIR = packages/rootless
else ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
    THEOS_PACKAGE_DIR = packages/roothide
else
    THEOS_PACKAGE_DIR = packages/rootful
endif

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = liveoffsetpatcher

$(TWEAK_NAME)_CFLAGS = -fobjc-arc -fvisibility=hidden -I"$(THEOS_PROJECT_DIR)" -I"$(THEOS_PROJECT_DIR)/Util" -I"$(THEOS_PROJECT_DIR)/KittyMemory" -I"$(THEOS_PROJECT_DIR)/KittyMemory/Deps/includes" -I"$(THEOS_PROJECT_DIR)/capstone/include" -Wno-deprecated-declarations

$(TWEAK_NAME)_CCFLAGS = -std=c++11 -fno-rtti -fno-exceptions -DNDEBUG -fno-objc-arc -O2 -I"$(THEOS_PROJECT_DIR)" -I"$(THEOS_PROJECT_DIR)/Util" -I"$(THEOS_PROJECT_DIR)/KittyMemory" -I"$(THEOS_PROJECT_DIR)/KittyMemory/Deps/includes" -I"$(THEOS_PROJECT_DIR)/capstone/include"

$(TWEAK_NAME)_LDFLAGS += "$(THEOS_PROJECT_DIR)/KittyMemory/Deps/libs-ios/$(THEOS_CURRENT_ARCH)/libkeystone.a" "$(THEOS_PROJECT_DIR)/capstone/libs-ios/libcapstone.a"

$(TWEAK_NAME)_FILES = Tweak.mm Settings/SettingsView.m PatchManager/PatchManager.mm Util/Logger.m Util/UIManager.mm $(wildcard KittyMemory/*.cpp)

include $(THEOS_MAKE_PATH)/tweak.mk

clean::
	rm -rf .theos
