export THEOS_PACKAGE_SCHEME = rootless
export ARCHS = arm64 arm64e
export TARGET = iphone:clang:latest:15.0

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = WiFiKiller

WiFiKiller_FILES = WiFiKiller/WiFiKillerApp.swift WiFiKiller/ContentView.swift
WiFiKiller_FRAMEWORKS = UIKit SwiftUI
WiFiKiller_CODESIGN_FLAGS = -SWiFiKiller/WiFiKiller.entitlements
WiFiKiller_INSTALL_PATH = /Applications

include $(THEOS_MAKE_PATH)/application.mk

after-install::
	install.exec "chmod 755 /var/jb/usr/local/bin/wifikillerd"