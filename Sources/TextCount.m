#import "TextCount.h"

static NSUInteger CountSubstrings(NSString *text, NSStringEnumerationOptions unit) {
    __block NSUInteger count = 0;
    [text enumerateSubstringsInRange:NSMakeRange(0, text.length)
                             options:unit | NSStringEnumerationSubstringNotRequired
                          usingBlock:^(__unused NSString *substring, __unused NSRange range,
                                       __unused NSRange enclosingRange, __unused BOOL *stop) {
        count++;
    }];
    return count;
}

NPTextCount NPCountText(NSString *text) {
    return (NPTextCount){
        .words = CountSubstrings(text, NSStringEnumerationByWords),
        .characters = CountSubstrings(text, NSStringEnumerationByComposedCharacterSequences),
    };
}

NSString *NPTextCountDescription(NPTextCount count, BOOL selection) {
    NSString *words = [NSNumberFormatter localizedStringFromNumber:@(count.words) numberStyle:NSNumberFormatterDecimalStyle];
    NSString *characters = [NSNumberFormatter localizedStringFromNumber:@(count.characters)
                                                            numberStyle:NSNumberFormatterDecimalStyle];
    return [NSString stringWithFormat:@"%@%@ %@, %@ %@", selection ? @"Selection: " : @"",
            words, count.words == 1 ? @"word" : @"words",
            characters, count.characters == 1 ? @"character" : @"characters"];
}
