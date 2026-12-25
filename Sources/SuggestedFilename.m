#import "SuggestedFilename.h"

static const NSUInteger NPSuggestedNameLimit = 64;

static NSString *FirstNonblankLine(NSString *text) {
    __block NSString *found = @"";
    [text enumerateLinesUsingBlock:^(NSString *line, BOOL *stop) {
        found = [line stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        *stop = found.length > 0;
    }];
    return found;
}

NSString *NPSuggestedFilename(NSString *text, NSString *extension) {
    NSMutableCharacterSet *separators = [NSMutableCharacterSet characterSetWithCharactersInString:@"/:\x7f"];
    [separators addCharactersInRange:NSMakeRange(0, 0x20)];
    // A leading dot hides the file, and a trailing one doubles up with the extension.
    NSMutableCharacterSet *edges = [NSMutableCharacterSet whitespaceAndNewlineCharacterSet];
    [edges addCharactersInString:@"."];

    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    for (NSString *part in [FirstNonblankLine(text) componentsSeparatedByCharactersInSet:separators]) {
        NSString *trimmed = [part stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
        if (trimmed.length) [parts addObject:trimmed];
    }
    NSString *name = [[parts componentsJoinedByString:@"-"] stringByTrimmingCharactersInSet:edges];
    NSArray<NSString *> *noteExtensions = @[@"txt", @"md", @"markdown"];
    // Remove the extension first so the length limit can't cut it in half.
    if ([noteExtensions containsObject:name.pathExtension.lowercaseString]) {
        name = name.stringByDeletingPathExtension;
    }
    if (name.length > NPSuggestedNameLimit) {
        name = [name substringToIndex:[name rangeOfComposedCharacterSequenceAtIndex:NPSuggestedNameLimit].location];
    }
    name = [name stringByTrimmingCharactersInSet:edges];
    // Shortening or trimming the title can expose another note extension.
    while ([noteExtensions containsObject:name.pathExtension.lowercaseString]) {
        name = [name.stringByDeletingPathExtension stringByTrimmingCharactersInSet:edges];
    }
    return [NSString stringWithFormat:@"%@.%@", name.length ? name : @"Untitled", extension];
}
