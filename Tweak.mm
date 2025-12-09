#import <Foundation/Foundation.h>
#import "Util/UIManager.h"
#import "PatchManager/PatchManager.h"
#include <unistd.h>

__attribute__((constructor))
static void initialize() {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        int max_tries = 5000; // 5000 * 1ms = 5 seconds timeout
        
        while (max_tries > 0) {
            if ([PatchManager isUnityFrameworkLoaded]) {
                break;
            }
            max_tries--;
            usleep(1000); // 1ms
        }
        
        dispatch_async(dispatch_get_main_queue(), ^{
            setupMainMenu();
            applyInitialPatches();
        });
    });
}
