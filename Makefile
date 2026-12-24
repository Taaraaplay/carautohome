export ARCHS = arm64 arm64e
export TARGET = iphone:clang:latest:15.0
export THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = CarFlowAuto
CarFlowAuto_FILES = Tweak.x
CarFlowAuto_CFLAGS = -fobjc-arc
CarFlowAuto_FRAMEWORKS = UIKit AVFoundation

include $(THEOS_MAKE_PATH)/tweak.mk
