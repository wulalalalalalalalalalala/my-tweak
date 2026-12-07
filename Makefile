include $(THEOS)/makefiles/common.mk

TWEAK_NAME = LCForcePlayback

LCForcePlayback_USE_MODULES = 0

LCForcePlayback_FILES = Tweak.xm
LCForcePlayback_FRAMEWORKS = AVFoundation UIKit
LCForcePlayback_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/tweak.mk
