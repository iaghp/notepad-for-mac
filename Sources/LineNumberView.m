#import "LineNumberView.h"
#import "LiveEditor.h"

static const CGFloat NPLineNumberLeading = 10;
static const CGFloat NPLineNumberTrailing = 2;

NSArray<NSNumber *> *NPLineStarts(NSString *text) {
    NSMutableArray<NSNumber *> *starts = [NSMutableArray arrayWithObject:@0];
    NSUInteger position = 0;
    while (position < text.length) {
        NSUInteger end, contentsEnd;
        [text getLineStart:NULL end:&end contentsEnd:&contentsEnd forRange:NSMakeRange(position, 0)];
        if (end == contentsEnd) break;
        [starts addObject:@(end)];
        position = end;
    }
    return starts;
}

@interface NPLineNumberView ()
@property (nonatomic, strong, nullable) NSArray<NSNumber *> *lineStarts;
@end

@implementation NPLineNumberView

- (instancetype)initWithScrollView:(NSScrollView *)scrollView orientation:(NSRulerOrientation)orientation {
    self = [super initWithScrollView:scrollView orientation:orientation];
    if (self) {
        NSTextView *editor = scrollView.documentView;
        self.clientView = editor;
        self.reservedThicknessForMarkers = 0;
        self.reservedThicknessForAccessoryView = 0;
        // Views no longer clip their drawing by default on macOS 14.
        self.clipsToBounds = YES;
        self.accessibilityElement = NO;
        scrollView.contentView.postsBoundsChangedNotifications = YES;
        editor.postsFrameChangedNotifications = YES;
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        [center addObserver:self selector:@selector(editorMoved:) name:NSViewBoundsDidChangeNotification
                     object:scrollView.contentView];
        [center addObserver:self selector:@selector(editorMoved:) name:NSViewFrameDidChangeNotification object:editor];
        [center addObserver:self selector:@selector(editorMoved:) name:NSTextViewDidChangeTypingAttributesNotification
                     object:editor];
        [center addObserver:self selector:@selector(textEdited:) name:NSTextStorageDidProcessEditingNotification
                     object:editor.textStorage];
        [self updateThickness];
    }
    return self;
}

- (BOOL)isFlipped {
    return YES;
}

- (NPLiveEditor *)editor {
    return (NPLiveEditor *)self.clientView;
}

- (void)editorMoved:(NSNotification *)notification {
    self.needsDisplay = YES;
}

- (void)textEdited:(NSNotification *)notification {
    NSTextStorage *storage = notification.object;
    if (storage.editedMask & NSTextStorageEditedCharacters) self.lineStarts = nil;
    // Changing the width lays out text again, so wait until this edit is finished.
    [self refresh];
}

- (void)refresh {
    self.needsLayout = YES;
    self.needsDisplay = YES;
}

- (void)layout {
    [super layout];
    [self updateThickness];
}

- (NSArray<NSNumber *> *)currentLineStarts {
    if (!self.lineStarts) self.lineStarts = NPLineStarts([self editor].string);
    return self.lineStarts;
}

- (NSDictionary<NSAttributedStringKey, id> *)numberAttributes {
    CGFloat size = MAX(9, [[self editor] effectiveTextSize] * 0.8);
    return @{
        NSFontAttributeName: [NSFont monospacedDigitSystemFontOfSize:size weight:NSFontWeightRegular],
        NSForegroundColorAttributeName: NSColor.secondaryLabelColor,
    };
}

- (void)updateThickness {
    NSUInteger digits = MAX(2, @([self currentLineStarts].count).stringValue.length);
    CGFloat width = [@"0" sizeWithAttributes:[self numberAttributes]].width * digits;
    CGFloat thickness = ceil(NPLineNumberLeading + width + NPLineNumberTrailing);
    if (self.ruleThickness == thickness) return;
    self.ruleThickness = thickness;
    [self.scrollView tile];
}

- (void)enumerateLinesInRect:(NSRect)rect usingBlock:(void (NS_NOESCAPE ^)(NSUInteger number, CGFloat baseline))block {
    NPLiveEditor *editor = [self editor];
    NSLayoutManager *layout = editor.layoutManager;
    CGFloat top = editor.textContainerOrigin.y;
    // Use the full width so scrolling sideways doesn't skip short lines.
    NSRect bounds = NSMakeRect(0, NSMinY(rect) - top, NSWidth(editor.bounds), NSHeight(rect));
    NSRange glyphs = [layout glyphRangeForBoundingRect:bounds inTextContainer:editor.textContainer];
    NSRange characters = [layout characterRangeForGlyphRange:glyphs actualGlyphRange:NULL];
    NSArray<NSNumber *> *starts = [self currentLineStarts];
    NSUInteger length = editor.string.length;
    NSUInteger number = [starts indexOfObject:@(characters.location) inSortedRange:NSMakeRange(0, starts.count)
                                     options:NSBinarySearchingInsertionIndex | NSBinarySearchingLastEqual
                             usingComparator:^NSComparisonResult(NSNumber *a, NSNumber *b) { return [a compare:b]; }];
    for (; number <= starts.count; number++) {
        NSUInteger start = starts[number - 1].unsignedIntegerValue;
        if (start == length) {
            NSRect line = [editor trailingListLine];
            NSFont *font = editor.typingAttributes[NSFontAttributeName] ?: editor.font;
            if (NSMinY(line) < NSMaxY(bounds)) block(number, top + NSMinY(line) + [layout defaultBaselineOffsetForFont:font]);
            return;
        }
        if (start >= NSMaxRange(characters)) return;
        NSUInteger glyph = [layout glyphIndexForCharacterAtIndex:start];
        NSRect line = [layout lineFragmentRectForGlyphAtIndex:glyph effectiveRange:NULL];
        block(number, top + NSMinY(line) + [layout locationForGlyphAtIndex:glyph].y);
    }
}

- (void)drawRect:(NSRect)dirtyRect {
    if (self.scrollView.drawsBackground) {
        [self.scrollView.backgroundColor setFill];
        NSRectFill(dirtyRect);
    }
    NPLiveEditor *editor = [self editor];
    NSDictionary *attributes = [self numberAttributes];
    CGFloat ascender = [attributes[NSFontAttributeName] ascender];
    CGFloat right = self.ruleThickness - NPLineNumberTrailing;
    [self enumerateLinesInRect:editor.visibleRect usingBlock:^(NSUInteger number, CGFloat baseline) {
        NSString *label = @(number).stringValue;
        CGFloat y = [self convertPoint:NSMakePoint(0, baseline) fromView:editor].y - ascender;
        [label drawAtPoint:NSMakePoint(right - [label sizeWithAttributes:attributes].width, y) withAttributes:attributes];
    }];
}

@end
