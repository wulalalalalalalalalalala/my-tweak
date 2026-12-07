TARGET := LCForcePlayback
TARGET_VERSION := 1.0
PACKAGE_NAME := com.yourname.lcforceplayback

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = LCForcePlayback

LCForcePlayback_FILES = Tweak.xm
LCForcePlayback_FRAMEWORKS = AVFoundation UIKit
LCForcePlayback_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/tweak.mk
