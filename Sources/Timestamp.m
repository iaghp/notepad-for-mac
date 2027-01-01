#import "Timestamp.h"

NSString *NPTimestamp(NSDate *date, NSLocale *locale, NSTimeZone *timeZone) {
    NSDateFormatter *formatter = [NSDateFormatter new];
    formatter.locale = locale;
    formatter.timeZone = timeZone;
    formatter.dateStyle = NSDateFormatterShortStyle;
    formatter.timeStyle = NSDateFormatterShortStyle;
    // macOS puts a narrow no-break space before AM and PM, which a typed search for the time wouldn't match.
    return [[formatter stringFromDate:date] stringByReplacingOccurrencesOfString:@"\u202F" withString:@" "];
}
