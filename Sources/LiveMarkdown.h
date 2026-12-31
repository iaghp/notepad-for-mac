#import <Foundation/Foundation.h>
#import "LiveFormatting.h"

NS_ASSUME_NONNULL_BEGIN

@interface NPInlineMatch : NSObject
@property (nonatomic, readonly) NSRange sourceRange;
@property (nonatomic, readonly) NSRange contentRange;
@property (nonatomic, readonly) NPInlineStyle style;
@property (nonatomic, copy, readonly, nullable) NSString *destination;
@end

typedef NS_ENUM(NSUInteger, NPMarkdownTextMode) {
    NPMarkdownFormatted,
    NPMarkdownLiteralTasks,
    NPMarkdownLiteralText,
};

BOOL NPMarkdownHasTasks(NSAttributedString *text, NPBlockStyle trailingBlock);
NSMutableAttributedString *NPDecodeMarkdown(NSString *source, NPBlockStyle * _Nullable trailingBlock);
NSString *NPEncodeMarkdown(NSAttributedString *text, NPBlockStyle trailingBlock);
NSMutableAttributedString *NPDecodeMarkdownWithListLevel(NSString *source, NPBlockStyle * _Nullable trailingBlock,
                                                         NSUInteger * _Nullable trailingListLevel);
NSMutableAttributedString *NPDecodeMarkdownWithOptions(NSString *source, NPBlockStyle * _Nullable trailingBlock,
                                                       NSUInteger * _Nullable trailingListLevel, BOOL checkboxesEnabled);
NSString *NPEncodeMarkdownWithListLevel(NSAttributedString *text, NPBlockStyle trailingBlock, NSUInteger trailingListLevel);
NSString *NPEncodeMarkdownWithOptions(NSAttributedString *text, NPBlockStyle trailingBlock, NSUInteger trailingListLevel,
                                      NPMarkdownTextMode mode);
NSString *NPEncodeMarkdownPreservingSource(NSAttributedString *text, NPBlockStyle trailingBlock, NSUInteger trailingListLevel,
                                            NPMarkdownTextMode mode, NSString * _Nullable originalSource);
NSString *NPEncodeMarkdownSelection(NSAttributedString *text, NSRange selection, NPMarkdownTextMode mode);
NPInlineMatch * _Nullable NPMarkdownInlineEndingAt(NSString *line, NSUInteger end);

NS_ASSUME_NONNULL_END
