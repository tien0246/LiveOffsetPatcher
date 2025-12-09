#import "UIManager.h"
#import "Settings/SettingsView.h"
#import "PatchManager/PatchManager.h"

NSString * const kLivePatcherConfigsKey = @"LivePatcherConfigs";

static NSArray<NSString *> *targetOptions;

void setupDynamicPatchComponents(void);

static void updateConfig(NSUInteger index, NSString *key, id value) {
    NSMutableArray *configs = [[[NSUserDefaults standardUserDefaults] arrayForKey:kLivePatcherConfigsKey] mutableCopy];
    if (index < configs.count) {
        NSMutableDictionary *thisConfig = [configs[index] mutableCopy];
        thisConfig[key] = value;
        configs[index] = thisConfig;
        [[NSUserDefaults standardUserDefaults] setObject:configs forKey:kLivePatcherConfigsKey];
        [[NSUserDefaults standardUserDefaults] synchronize];
    }
}

void setupDynamicPatchComponents() {
    SettingsView *settings = [SettingsView shared];
    if (settings.tabs.count == 0) return;
    MenuTab *mainTab = settings.tabs[0];

    while (mainTab.components.count > 1) {
        [mainTab.components removeLastObject];
    }
    
    NSArray<NSDictionary *> *configs = [[NSUserDefaults standardUserDefaults] arrayForKey:kLivePatcherConfigsKey];

    [configs enumerateObjectsUsingBlock:^(NSDictionary *config, NSUInteger idx, BOOL * _Nonnull stop) {
        
        NSString *patchTitle = [NSString stringWithFormat:@"Patch #%lu", (unsigned long)idx + 1];
        
        [settings addComponent:[MenuComponent switchComponentWithTitle:patchTitle
                                                                    key:nil
                                                                initial:[config[@"enabled"] boolValue]
                                                          changeHandler:^(BOOL on) {
            
            NSDictionary *currentConfig = [[[[NSUserDefaults standardUserDefaults] arrayForKey:kLivePatcherConfigsKey] mutableCopy] objectAtIndex:idx];
            updateConfig(idx, @"enabled", @(on));
            if (on) {
                [PatchManager applyPatchForConfiguration:currentConfig];
            } else {
                [PatchManager restorePatchForConfiguration:currentConfig];
            }
        }] toTab:0];

        NSInteger initialTargetIndex = [config[@"targetIndex"] integerValue];
        if (initialTargetIndex < 0 || initialTargetIndex >= targetOptions.count) {
            initialTargetIndex = 0;
        }

        [settings addComponent:[MenuComponent dropdownComponentWithTitle:@"Target"
                                                                      key:nil
                                                                  options:targetOptions
                                                          initialSelected:initialTargetIndex
                                                            changeHandler:^(NSInteger selectedIndex) {
            updateConfig(idx, @"targetIndex", @(selectedIndex));
            if (selectedIndex < targetOptions.count) {
                updateConfig(idx, @"target", targetOptions[selectedIndex]);
            }
        }] toTab:0];


        [settings addComponent:[MenuComponent textInputComponentWithTitle:@"Offset"
                                                                        key:nil
                                                                placeholder:@"0x123456"
                                                                    initial:config[@"offset"]
                                                              changeHandler:^(NSString *newText) {
            updateConfig(idx, @"offset", newText);
        }] toTab:0];

        [settings addComponent:[MenuComponent textInputComponentWithTitle:@"Value"
                                                                        key:nil
                                                                placeholder:@"00112233"
                                                                    initial:config[@"value"]
                                                              changeHandler:^(NSString *newText) {
            updateConfig(idx, @"value", newText);
        }] toTab:0];
        
        [settings addComponent:[MenuComponent buttonComponentWithTitle:@"Delete"
                                                                     key:nil
                                                           actionHandler:^{
            [PatchManager restorePatchForConfiguration:config];
            NSMutableArray *mutableConfigs = [[[[NSUserDefaults standardUserDefaults] arrayForKey:kLivePatcherConfigsKey] mutableCopy] mutableCopy];
            [mutableConfigs removeObjectAtIndex:idx];
            [[NSUserDefaults standardUserDefaults] setObject:mutableConfigs forKey:kLivePatcherConfigsKey];
            [[NSUserDefaults standardUserDefaults] synchronize];
            setupDynamicPatchComponents();
        }] toTab:0];
        
        [settings addComponent:[MenuComponent labelComponentWithText:@" "
                                                              fontSize:8
                                                             alignment:NSTextAlignmentCenter
                                                            fontWeight:UIFontWeightLight] toTab:0];
    }];
    
    [settings reloadTabContent];
}

void setupMainMenu() {
    NSMutableArray *availableTargets = [NSMutableArray array];
    if ([PatchManager isUnityFrameworkLoaded]) {
        [availableTargets addObject:@"UnityFramework"];
    }
    NSString *mainExec = [PatchManager getMainExecutableName];
    if (mainExec) {
        [availableTargets addObject:mainExec];
    }
    targetOptions = [availableTargets copy];


    SettingsView *settings = [SettingsView shared];
    [settings addTabWithTitle:@"Patches"];
    [settings addTabWithTitle:@"Settings"];

    [settings addComponent:[MenuComponent buttonComponentWithTitle:@"Add New Patch"
                                                                 key:nil
                                                       actionHandler:^{
        NSMutableArray *configs = [[[NSUserDefaults standardUserDefaults] arrayForKey:kLivePatcherConfigsKey] mutableCopy] ?: [NSMutableArray array];
        
        NSString *defaultTarget = targetOptions.count > 0 ? targetOptions[0] : @"";

        [configs addObject:@{
            @"enabled": @(NO),
            @"target": defaultTarget,
            @"targetIndex": @(0)
        }];

        [[NSUserDefaults standardUserDefaults] setObject:configs forKey:kLivePatcherConfigsKey];
        [[NSUserDefaults standardUserDefaults] synchronize];
        
        setupDynamicPatchComponents();
    }] toTab:0];

    [settings addComponent:[MenuComponent themeSelectorComponentWithTitle:@"Theme"
                                                                        key:@""
                                                            initialSelected:ThemeIdentifierDefault]
                     toTab:1];

    setupDynamicPatchComponents();
}

void applyInitialPatches() {
    NSArray<NSDictionary *> *configs = [[NSUserDefaults standardUserDefaults] arrayForKey:kLivePatcherConfigsKey];
    for (NSDictionary *config in configs) {
        if ([config[@"enabled"] boolValue]) {
            [PatchManager applyPatchForConfiguration:config];
        }
    }
}
