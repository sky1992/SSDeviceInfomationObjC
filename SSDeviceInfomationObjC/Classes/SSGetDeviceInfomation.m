//
//  SSGetDeviceInfomation.m
//  PermissionObjC
//
//  Created by Alien on 2026/11/26.
//

#import "SSGetDeviceInfomation.h"
#import <Network/Network.h>
#import <CoreTelephony/CTTelephonyNetworkInfo.h>
#import <mach/mach.h>
#import <sys/sysctl.h>

@implementation SSGetDeviceInfomation

+ (NSString *)processorCount {
    return [NSString stringWithFormat:@"%ld", (long)[[NSProcessInfo processInfo] processorCount]];
}

+ (NSString *)language {
    NSArray<NSString *> *langs = [NSLocale preferredLanguages];
    if (langs.count == 0) {
        return @"null";
    }
    NSString *first = langs.firstObject;
    NSArray *comps = [first componentsSeparatedByString:@"-"];
    if (comps.count > 0) {
        return comps.firstObject;
    }
    return @"null";
}

+ (int64_t)longDiskSpace {
    NSString *home = NSHomeDirectory();
    NSError *err = nil;
    NSDictionary *attr = [[NSFileManager defaultManager] attributesOfFileSystemForPath:home error:&err];
    if (!attr) {
        return -1;
    }
    NSNumber *sz = attr[NSFileSystemSize];
    if (!sz) {
        return -1;
    }
    int64_t val = sz.longLongValue;
    if (val <= 0) {
        return -1;
    }
    return val;
}

+ (int64_t)longFreeDiskSpace {
    NSString *home = NSHomeDirectory();
    NSError *err = nil;
    NSDictionary *attr = [[NSFileManager defaultManager] attributesOfFileSystemForPath:home error:&err];
    if (!attr) {
        return -1;
    }
    NSNumber *free = attr[NSFileSystemFreeSize];
    if (!free) {
        return -1;
    }
    int64_t val = free.longLongValue;
    if (val <= 0) {
        return -1;
    }
    return val;
}

+ (NSString *)formatMemory:(int64_t)space {
    double gb = (double)space / 1024.0 / 1024.0 / 1024.0;
    return [NSString stringWithFormat:@"%.6f", gb];
}

+ (NSString *)diskSpace {
    int64_t s = [self longDiskSpace];
    if (s <= 0) {
        return @"0";
    }
    NSString *fmt = [self formatMemory:s];
    if (fmt.length == 0) {
        return @"0";
    }
    return fmt;
}

+ (NSString *)freeDiskSpace {
    int64_t s = [self longFreeDiskSpace];
    if (s <= 0) {
        return @"0";
    }
    NSString *fmt = [self formatMemory:s];
    if (fmt.length == 0) {
        return @"0";
    }
    return fmt;
}

+ (double)totalMemory {
    uint64_t phyMem = [NSProcessInfo processInfo].physicalMemory;
    double totalMem = (double)phyMem / 1024.0 / 1024.0;
    const int toNearest = 256;
    int rem = (int)totalMem % toNearest;
    if (rem >= toNearest / 2) {
        totalMem = (double)(((int)totalMem - rem) + 256);
    } else {
        totalMem = (double)((int)totalMem - rem);
    }
    if (totalMem <= 0) {
        return -1;
    }
    return totalMem;
}

+ (NSString *)totalMemoryGB {
    double t = [self totalMemory];
    return [NSString stringWithFormat:@"%.6f", t / 1024.0];
}

+ (NSString *)canUseMemory {
    uint64_t phyMem = [NSProcessInfo processInfo].physicalMemory;
    double totalGB = (double)phyMem / 1024.0 / 1024.0 / 1024.0;
    
    vm_size_t pageSize = 0;
    vm_statistics64_data_t vmStats;
    mach_msg_type_number_t infoCount = sizeof(vmStats) / sizeof(natural_t);
    kern_return_t ret = host_page_size(mach_host_self(), &pageSize);
    if (ret != KERN_SUCCESS) {
        return @"-1";
    }
    ret = host_statistics64(mach_host_self(), HOST_VM_INFO64, (host_info64_t)&vmStats, &infoCount);
    if (ret != KERN_SUCCESS) {
        return @"-1";
    }
    double used = (double)(vmStats.active_count + vmStats.inactive_count + vmStats.wire_count) * (double)pageSize;
    double avail = totalGB - used / 1024.0 / 1024.0 / 1024.0;
    if (avail < 0) avail = 0;
    return [NSString stringWithFormat:@"%.6f", avail];
}

+ (NSString *)networkInfo {
    CTTelephonyNetworkInfo *info = [[CTTelephonyNetworkInfo alloc] init];
    NSDictionary *radio = info.serviceCurrentRadioAccessTechnology;
    if (radio.allValues.count == 0) {
        return @"0";
    }
    NSString *tech = radio.allValues.firstObject;
    if ([tech isEqualToString:CTRadioAccessTechnologyNR] || [tech isEqualToString:CTRadioAccessTechnologyNRNSA]) {
        return @"5";
    } else if ([tech isEqualToString:CTRadioAccessTechnologyLTE]) {
        return @"4";
    } else if ([tech isEqualToString:CTRadioAccessTechnologyWCDMA] || [tech isEqualToString:CTRadioAccessTechnologyHSDPA]) {
        return @"3";
    } else if ([tech isEqualToString:CTRadioAccessTechnologyGPRS] || [tech isEqualToString:CTRadioAccessTechnologyEdge]) {
        return @"2";
    }
    return @"0";
}

+ (NSString *)networkType {
    __block NSString *net = @"0";
    dispatch_semaphore_t sem = dispatch_semaphore_create(0);
    nw_path_monitor_t monitor = nw_path_monitor_create();
    nw_path_monitor_set_queue(monitor, dispatch_queue_create("com.ss.deviceinfo.net", DISPATCH_QUEUE_SERIAL));
    nw_path_monitor_set_update_handler(monitor, ^(nw_path_t path) {
        if (nw_path_uses_interface_type(path, nw_interface_type_wifi)) {
            net = @"1";
        } else if (nw_path_uses_interface_type(path, nw_interface_type_cellular)) {
            net = [self networkInfo];
        } else {
            net = @"0";
        }
        dispatch_semaphore_signal(sem);
        nw_path_monitor_cancel(monitor);
    });
    nw_path_monitor_start(monitor);
    dispatch_time_t timeout = dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC));
    dispatch_semaphore_wait(sem, timeout);
    return net;
}

+ (NSString *)isVpn {
    NSArray *prefixes = @[@"tap", @"tun", @"ppp", @"ipsec", @"utun"];
    CFDictionaryRef proxyDict = CFNetworkCopySystemProxySettings();
    if (!proxyDict) {
        return @"false";
    }
    BOOL vpnOn = NO;
    const void *scopedRaw = CFDictionaryGetValue(proxyDict, CFSTR("__SCOPED__"));
    if (scopedRaw) {
        NSDictionary *scoped = (__bridge NSDictionary *)scopedRaw;
        for (NSString *key in scoped.allKeys) {
            NSString *low = key.lowercaseString;
            for (NSString *pfx in prefixes) {
                if ([low hasPrefix:pfx]) {
                    vpnOn = YES;
                    break;
                }
            }
            if (vpnOn) break;
        }
    }
    CFRelease(proxyDict);
    return vpnOn ? @"true" : @"false";
}

+ (NSString *)isJailBroken {
    BOOL cydia = [[NSFileManager defaultManager] fileExistsAtPath:@"/Applications/Cydia.app"];
    BOOL apt = [[NSFileManager defaultManager] fileExistsAtPath:@"/private/var/lib/apt/"];
    return (cydia || apt) ? @"true" : @"false";
}

+ (NSString *)debugger {
    int mib[4] = {CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()};
    struct kinfo_proc info;
    size_t sz = sizeof(info);
    memset(&info, 0, sz);
    int ret = sysctl(mib, 4, &info, &sz, NULL, 0);
    if (ret != 0) {
        return @"false";
    }
    if (info.kp_proc.p_flag & P_TRACED) {
        return @"true";
    }
    return @"false";
}

@end

