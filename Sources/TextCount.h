#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef struct {
    NSUInteger words;
    NSUInteger characters;
} NPTextCount;

// Words follow the text's language, and a composed character such as an emoji sequence counts once.
NPTextCount NPCountText(NSString *text);
NSString *NPTextCountDescription(NPTextCount count, BOOL selection);

NS_ASSUME_NONNULL_END
