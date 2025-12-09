#import <Foundation/Foundation.h>
#include "Logger.h"

void Log(const char* format, ...) {
    va_list args;
    va_start(args, format);
    NSString *formattedString = [[NSString alloc] initWithFormat:[NSString stringWithUTF8String:format] arguments:args];
    NSLog(@"[liveoffsetpatcher] %@", formattedString);
    va_end(args);
}
