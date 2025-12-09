#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface PatchManager : NSObject
+ (void)applyPatchForConfiguration:(NSDictionary *)config;
+ (void)restorePatchForConfiguration:(NSDictionary *)config;
+ (NSString *)getMainExecutableName;
+ (BOOL)isUnityFrameworkLoaded;
+ (uintptr_t)findImageBase:(NSString *)imageName;
@end

NS_ASSUME_NONNULL_END