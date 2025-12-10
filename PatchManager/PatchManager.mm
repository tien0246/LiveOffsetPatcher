#import "PatchManager.h"
#import "Util/Logger.h"
#import <mach-o/dyld.h>
#import <map>
#import <string>
#import "KittyMemory/MemoryPatch.hpp"
#import <capstone/capstone.h>

static std::map<std::string, MemoryPatch> g_activePatches;
static std::map<std::string, uintptr_t> g_cachedImageBases;

static NSString *disassemble(NSData *data, uintptr_t address) {
    if (!data) return @"";
    csh handle;
    cs_insn *insn;
    size_t count;

    if (cs_open(CS_ARCH_AARCH64, CS_MODE_ARM, &handle) != CS_ERR_OK) {
        return @"";
    }

    count = cs_disasm(handle, (const uint8_t *)[data bytes], [data length], address, 0, &insn);
    
    NSMutableString *result = [NSMutableString new];
    if (count > 0) {
        for (size_t i = 0; i < count; i++) {
            [result appendFormat:@"%s %s", insn[i].mnemonic, insn[i].op_str];
            if (i < count - 1) {
                [result appendString:@"; "];
            }
        }
        cs_free(insn, count);
    } else {
        [result setString:@"..."];
    }

    cs_close(&handle);
    return result;
}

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

static MemoryPatch createPatchFromConfiguration(NSDictionary *config) {
    NSString *target = config[@"target"];
    NSString *offsetStr = config[@"offset"];
    NSString *valueStr = config[@"value"];
    if (!target || !offsetStr || !valueStr) return MemoryPatch();

    uintptr_t base = [PatchManager findImageBase:target];
    if (base == 0) {
        Log("Could not find image for target: %@", target);
        return MemoryPatch();
    }

    unsigned long long offset = 0;
    [[NSScanner scannerWithString:offsetStr] scanHexLongLong:&offset];
    uintptr_t address = base + offset;

    MemoryPatch patch = MemoryPatch::createWithHex(address, [valueStr UTF8String]);
    if (!patch.isValid()) {
        patch = MemoryPatch::createWithAsm(address, MP_ASM_ARM64, [valueStr UTF8String], offset);
    }
    return patch;
}

+ (NSData *)readBytesAt:(NSString *)target offset:(NSString *)offsetStr length:(NSUInteger)length {
    uintptr_t base = [self findImageBase:target];
    if (base == 0) return nil;
    unsigned long long offset = 0;
    [[NSScanner scannerWithString:offsetStr] scanHexLongLong:&offset];
    uintptr_t address = base + offset;
    
    std::vector<uint8_t> buffer(length);
    if (KittyMemory::memRead(reinterpret_cast<void *>(address), buffer.data(), length)) {
        return [NSData dataWithBytes:buffer.data() length:length];
    }
    return nil;
}

+ (NSDictionary *)getPatchInfo:(NSDictionary *)config {
    NSString *configID = [self configID:config];
    std::string configIDStr = [configID UTF8String];
    
    MemoryPatch patch;
    bool isActive = g_activePatches.count(configIDStr);
    
    if (isActive) {
        patch = g_activePatches.at(configIDStr);
    } else {
        patch = createPatchFromConfiguration(config);
    }
    
    if (!patch.isValid()) return nil;
    
    uintptr_t address = patch.get_TargetAddress();

    const auto& replacementCode = patch.get_PatchCode();
    NSData *replacementData = [NSData dataWithBytes:replacementCode.data() length:replacementCode.size()];
    NSString *replacementAsm = disassemble(replacementData, address - [self findImageBase:config[@"target"]]);

    const auto& originalCode = patch.get_OrigCode();
    NSData *originalData = [NSData dataWithBytes:originalCode.data() length:originalCode.size()];
    NSString *originalAsm = disassemble(originalData, address - [self findImageBase:config[@"target"]]);
    
    return @{ @"original": originalAsm, @"replacement": replacementAsm };
}
+ (NSString *)configID:(NSDictionary *)config {
    return [NSString stringWithFormat:@"%@|%@|%@", config[@"target"], config[@"offset"], config[@"value"]];
}

+ (BOOL)applyPatchForConfiguration:(NSDictionary *)config {
    @autoreleasepool {
        NSString *configID = [self configID:config];
        std::string configIDStr = [configID UTF8String];

        if (g_activePatches.count(configIDStr)) {
            return YES;
        }

        MemoryPatch patch = createPatchFromConfiguration(config);
        
        if (patch.isValid() && patch.get_PatchSize() % 4 != 0) {
            Log("Patch size is not a multiple of 4.");
            return NO;
        }

        if (patch.isValid() && patch.Modify()) {
            Log("Patch applied for: %@", configID);
            g_activePatches[configIDStr] = patch;
            return YES;
        } else {
            Log("Failed to apply patch for: %@", configID);
            return NO;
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