ARCHS = arm64 arm64e
TARGET = iphone:clang:16.5:16.0
THEOS_PACKAGE_SCHEME = roothide
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = CarPlayTweaks
CarPlayTweaks_FILES = Tweak.xm
CarPlayTweaks_CFLAGS = -fobjc-arc
CarPlayTweaks_FRAMEWORKS = UIKit Foundation CoreGraphics QuartzCore
include $(THEOS_MAKE_PATH)/tweak.mk
SUBPROJECTS += Prefs
include $(THEOS_MAKE_PATH)/aggregate.mk
