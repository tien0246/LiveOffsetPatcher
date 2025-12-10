#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface PatchManager : NSObject
+ (BOOL)applyPatchForConfiguration:(NSDictionary *)config;
+ (void)restorePatchForConfiguration:(NSDictionary *)config;
+ (NSString *)getMainExecutableName;
+ (BOOL)isUnityFrameworkLoaded;
+ (uintptr_t)findImageBase:(NSString *)imageName;
+ (NSData *)readBytesAt:(NSString *)target offset:(NSString *)offsetStr length:(NSUInteger)length;
+ (NSDictionary *)getPatchInfo:(NSDictionary *)config;
@end

NS_ASSUME_NONNULL_END