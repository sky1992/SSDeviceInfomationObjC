//
//  SSDeviceInfomation.m
//  PermissionObjC
//
//  Created by Alien on 2026/11/26.
//

#import "SSDeviceInfomation.h"
#import "SSGetDeviceInfomation.h"
#import <NetworkExtension/NetworkExtension.h>
#import <UIKit/UIKit.h>
#import <AppTrackingTransparency/AppTrackingTransparency.h>
#import <AdSupport/AdSupport.h>

@implementation SSDeviceInfomation
+ (void)deviceInfomationWithCompletion:(void (^)(NSDictionary *info))completion {
    NSMutableDictionary *deviceInfo = [NSMutableDictionary dictionary];
    
    deviceInfo[@"screenHeight"] = @( (int)[self screenHeight] ).stringValue;
    deviceInfo[@"screenWidth"] = @( (int)[self screenWidth] ).stringValue;
    deviceInfo[@"screenBrightness"] = [self screen_brightness];
    deviceInfo[@"screenResolution"] = [self screenResolution];
    deviceInfo[@"batteryLevel"] = [self batteryLevel];
    deviceInfo[@"charged"] = [self charging];
    deviceInfo[@"proxied"] = [self proxied];
    deviceInfo[@"phoneMark"] = [self deviceName];
    
    deviceInfo[@"cashCanUse"] = SSGetDeviceInfomation.freeDiskSpace;
    deviceInfo[@"cashTotal"] = SSGetDeviceInfomation.diskSpace;
    deviceInfo[@"ramCanUse"] = SSGetDeviceInfomation.canUseMemory;
    deviceInfo[@"ramTotal"] = SSGetDeviceInfomation.totalMemoryGB;
    deviceInfo[@"cpuNum"] = SSGetDeviceInfomation.processorCount;
    deviceInfo[@"defaultLanguage"] = SSGetDeviceInfomation.language;
    deviceInfo[@"isvpn"] = SSGetDeviceInfomation.isVpn;
    deviceInfo[@"rooted"] = SSGetDeviceInfomation.isJailBroken;
    deviceInfo[@"debugged"] = SSGetDeviceInfomation.debugger;
    deviceInfo[@"defaultTimeZone"] = [self time_zone];
    deviceInfo[@"idfv"] = [self idfv];
    deviceInfo[@"idfa"] = [self idfa];
    deviceInfo[@"network"] = SSGetDeviceInfomation.networkType;
    
    [NEHotspotNetwork fetchCurrentWithCompletionHandler:^(NEHotspotNetwork * _Nullable network) {
        deviceInfo[@"wifiName"] = network.SSID ?: @"null";
        deviceInfo[@"wifiBssid"] = network.BSSID ?: @"null";
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) {
                completion(deviceInfo.copy);
            }
        });
    }];
}

+ (double)screenWidth {
    return UIScreen.mainScreen.bounds.size.width;
}

+ (double)screenHeight {
    return UIScreen.mainScreen.bounds.size.height;
}

+ (NSString *)screenResolution {
    CGFloat scale = UIScreen.mainScreen.scale;
    int w = (int)([self screenWidth] * scale);
    int h = (int)([self screenHeight] * scale);
    return [NSString stringWithFormat:@"%d-%d", w, h];
}

+ (NSString *)screen_brightness {
    CGFloat br = UIScreen.mainScreen.brightness;
    if (br < 0.0 || br > 1.0) {
        return @"-1";
    }
    return @((int)(br * 100)).stringValue;
}

+ (NSString *)charging {
    UIDevice.currentDevice.batteryMonitoringEnabled = YES;
    UIDeviceBatteryState state = UIDevice.currentDevice.batteryState;
    if (state == UIDeviceBatteryStateCharging || state == UIDeviceBatteryStateFull) {
        return @"true";
    }
    return @"false";
}

+ (NSString *)batteryLevel {
    UIDevice.currentDevice.batteryMonitoringEnabled = YES;
    float level = UIDevice.currentDevice.batteryLevel;
    if (level <= 0) {
        return @"-1";
    }
    return @((int)(level * 100)).stringValue;
}

+ (NSString *)proxied {
    CFDictionaryRef proxyRef = CFNetworkCopySystemProxySettings();
    if (!proxyRef) {
        return @"false";
    }
    NSURL *url = [NSURL URLWithString:@"http://www.apple.com"];
    CFArrayRef proxiesRef = CFNetworkCopyProxiesForURL((__bridge CFURLRef)url, proxyRef);
    CFRelease(proxyRef);
    
    NSArray *proxies = (__bridge_transfer NSArray *)proxiesRef;
    if (proxies.count == 0) {
        return @"false";
    }
    NSDictionary *first = proxies.firstObject;
    NSString *type = first[(__bridge NSString *)kCFProxyTypeKey];
    if ([type isEqualToString:(__bridge NSString *)kCFProxyTypeNone]) {
        return @"false";
    }
    return @"true";
}

+ (NSString *)deviceName {
    return UIDevice.currentDevice.name;
}

+ (NSString *)time_zone {
    return NSTimeZone.localTimeZone.name;
}

+ (NSString *)idfa {
    __block NSString *res = @"null";
    [ATTrackingManager requestTrackingAuthorizationWithCompletionHandler:^(ATTrackingManagerAuthorizationStatus status) {
        if (status == ATTrackingManagerAuthorizationStatusAuthorized) {
            res = ASIdentifierManager.sharedManager.advertisingIdentifier.UUIDString;
        }
    }];
    return res;
}

+ (NSString *)idfv {
    return UIDevice.currentDevice.identifierForVendor.UUIDString ?: @"null";
}
@end
