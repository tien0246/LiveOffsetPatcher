#import "PatchManager.h"
#import "Util/Logger.h"
#import <mach-o/dyld.h>
#import <map>
#import <string>
#import "KittyMemory/MemoryPatch.hpp"

static std::map<std::string, MemoryPatch> g_activePatches;
static std::map<std::string, uintptr_t> g_cachedImageBases;

@implementation PatchManager

+ (NSString *)getMainExecutableName {
    return [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleExecutable"];
}

+ (BOOL)isUnityFrameworkLoaded {
    uintptr_t base = [self findImageBase:@"UnityFramework"];
    return base != 0;
}

+ (uintptr_t)findImageBase:(NSString *)imageName {
    std::string imageNameStr = [imageName UTF8String];
    if (g_cachedImageBases.count(imageNameStr)) {
        return g_cachedImageBases[imageNameStr];
    }

    NSString *mainExecName = [self getMainExecutableName];
    if ([imageName isEqualToString:mainExecName]) {
        uintptr_t base = (uintptr_t)_dyld_get_image_header(0);
        g_cachedImageBases[imageNameStr] = base;
        Log("Found main executable %s at base address: 0x%lx", imageNameStr.c_str(), base);
        return base;
    }

    for (uint32_t i = 1; i < _dyld_image_count(); i++) {
        const char *name = _dyld_get_image_name(i);
        if (name && strstr(name, imageNameStr.c_str())) {
            uintptr_t base = (uintptr_t)_dyld_get_image_header(i);
            g_cachedImageBases[imageNameStr] = base;
            Log("Found %s at base address: 0x%lx", imageNameStr.c_str(), base);
            return base;
        }
    }
    return 0;
}

+ (NSString *)configID:(NSDictionary *)config {
    return [NSString stringWithFormat:@"%@|%@|%@", config[@"target"], config[@"offset"], config[@"value"]];
}

+ (void)applyPatchForConfiguration:(NSDictionary *)config {
    @autoreleasepool {
        NSString *configID = [self configID:config];
        std::string configIDStr = [configID UTF8String];

        if (g_activePatches.count(configIDStr)) {
            return;
        }

        NSString *target = config[@"target"];
        NSString *offsetStr = config[@"offset"];
        NSString *valueStr = config[@"value"];
        if (!target || !offsetStr || !valueStr) return;

        uintptr_t base = [self findImageBase:target];
        if (base == 0) {
            Log("Could not find image for target: %@", target);
            return;
        }

        unsigned long long offset = 0;
        [[NSScanner scannerWithString:offsetStr] scanHexLongLong:&offset];

        uintptr_t address = base + offset;
        MemoryPatch patch = MemoryPatch::createWithHex(address, [valueStr UTF8String]);
        
        if (patch.isValid() && patch.Modify()) {
            Log("Patch applied for: %@", configID);
            g_activePatches[configIDStr] = patch;
        } else {
            Log("Failed to apply patch for: %@", configID);
        }
    }
}

+ (void)restorePatchForConfiguration:(NSDictionary *)config {
    @autoreleasepool {
        NSString *configID = [self configID:config];
        std::string configIDStr = [configID UTF8String];

        if (g_activePatches.count(configIDStr)) {
            MemoryPatch& patch = g_activePatches.at(configIDStr);
            if (patch.isValid() && patch.Restore()) {
                Log("Patch restored for: %@", configID);
            } else {
                Log("Failed to restore patch for: %@", configID);
            }
            g_activePatches.erase(configIDStr);
        }
    }
}

@end