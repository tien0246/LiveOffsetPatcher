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

static void handleTextChange(NSUInteger idx, NSString *key, NSString *newText, SettingsView *settings) {
    NSArray *configs = [[NSUserDefaults standardUserDefaults] arrayForKey:kLivePatcherConfigsKey];
    if (idx >= configs.count) return;
    
    NSDictionary *oldConfig = configs[idx];
    BOOL isEnabled = [oldConfig[@"enabled"] boolValue];

    if (key && newText) {
        if (isEnabled) {
            [PatchManager restorePatchForConfiguration:oldConfig];
        }

        NSMutableDictionary *tempNewConfig = [oldConfig mutableCopy];
        tempNewConfig[key] = newText;

        if (isEnabled) {
            if ([PatchManager applyPatchForConfiguration:tempNewConfig]) {
                updateConfig(idx, key, newText);
            } else {
                [PatchManager applyPatchForConfiguration:oldConfig];
            }
        } else {
            updateConfig(idx, key, newText);
        }
    }
    
    configs = [[NSUserDefaults standardUserDefaults] arrayForKey:kLivePatcherConfigsKey];
    if (idx >= configs.count) return;
    NSDictionary *currentConfig = configs[idx];
    NSDictionary *patchInfo = [PatchManager getPatchInfo:currentConfig];

    NSString *infoLabelKey = [NSString stringWithFormat:@"infoLabel_%lu", (unsigned long)idx];
    MenuComponent *infoLabel = [settings findComponentForKey:infoLabelKey];
    if (infoLabel && patchInfo) {
        infoLabel.title = [NSString stringWithFormat:@"%@", patchInfo[@"original"]];
        infoLabel.rightTitle = [NSString stringWithFormat:@"%@", patchInfo[@"replacement"]];
    } else if (infoLabel) {
        infoLabel.title = @"";
        infoLabel.rightTitle = @"";
    }
    
    [settings reloadTabContent];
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
                NSDictionary *configToActOn = [[[[NSUserDefaults standardUserDefaults] arrayForKey:kLivePatcherConfigsKey] mutableCopy] objectAtIndex:idx];
                
                if (on) {
                    updateConfig(idx, @"enabled", @(YES));
                    [PatchManager applyPatchForConfiguration:configToActOn];
                } else {
                    [PatchManager restorePatchForConfiguration:configToActOn];
                    updateConfig(idx, @"enabled", @(NO));
                }
            } deleteActionHandler:^{
            [PatchManager restorePatchForConfiguration:config];
            NSMutableArray *mutableConfigs = [[[[NSUserDefaults standardUserDefaults] arrayForKey:kLivePatcherConfigsKey] mutableCopy] mutableCopy];
            [mutableConfigs removeObjectAtIndex:idx];
            [[NSUserDefaults standardUserDefaults] setObject:mutableConfigs forKey:kLivePatcherConfigsKey];
            [[NSUserDefaults standardUserDefaults] synchronize];
            setupDynamicPatchComponents();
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


        [settings addComponent:[MenuComponent doubleTextInputComponentWithTitle1:@"Offset"
                                                                             key1:nil
                                                                     placeholder1:@"0x123456"
                                                                         initial1:config[@"offset"]
                                                                   changeHandler1:^(NSString *newText) {
                                                                        handleTextChange(idx, @"offset", newText, settings);
                                                                    }
                                                                           title2:@"Value"
                                                                             key2:nil
                                                                     placeholder2:@"Hex or Asm (e.g., mov x0, #1; ret)"
                                                                         initial2:config[@"value"]
                                                                   changeHandler2:^(NSString *newText) {
                                                                        handleTextChange(idx, @"value", newText, settings);
                                                                    }] toTab:0];
        
        NSString *infoLabelKey = [NSString stringWithFormat:@"infoLabel_%lu", (unsigned long)idx];
        MenuComponent *infoLabel = [MenuComponent infoLabelComponentWithLeftText:@"" rightText:@""];
        infoLabel.key = infoLabelKey;
        [settings addComponent:infoLabel toTab:0];
        
        handleTextChange(idx, nil, nil, settings);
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
    
    [settings addComponent:[MenuComponent sliderComponentWithTitle:@"Menu Opacity"
                                                                 key:@"MenuOpacity"
                                                                 min:0.4
                                                                 max:1.0
                                                             initial:1.0]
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
