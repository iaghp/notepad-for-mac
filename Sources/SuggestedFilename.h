#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

// Uses the first nonblank line, or "Untitled" when that line has nothing usable in a filename.
NSString *NPSuggestedFilename(NSString *text, NSString *extension);

NS_ASSUME_NONNULL_END
