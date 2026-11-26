//
//  SSGetDeviceInfomation.h
//  PermissionObjC
//
//  Created by Alien on 2026/11/26.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SSGetDeviceInfomation : NSObject
@property (class, nonatomic, readonly) NSString *processorCount;
@property (class, nonatomic, readonly) NSString *language;
@property (class, nonatomic, readonly) NSString *diskSpace;
@property (class, nonatomic, readonly) NSString *freeDiskSpace;

@property (class, nonatomic, readonly) double totalMemory;
@property (class, nonatomic, readonly) NSString *totalMemoryGB;
@property (class, nonatomic, readonly) NSString *canUseMemory;

@property (class, nonatomic, readonly) NSString *networkType;
@property (class, nonatomic, readonly) NSString *isVpn;
@property (class, nonatomic, readonly) NSString *isJailBroken;
@property (class, nonatomic, readonly) NSString *debugger;
@end

NS_ASSUME_NONNULL_END
