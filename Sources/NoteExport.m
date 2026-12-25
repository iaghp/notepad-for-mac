#import "NoteExport.h"
#import "SuggestedFilename.h"

static const NSUInteger NPFilenameByteLimit = 255;

@interface NPNoteExport ()
@property (nonatomic, copy, readwrite) NSArray<NSURL *> *exportedFiles;
@property (nonatomic, copy, readwrite) NSArray<NSString *> *skippedNotes;
@property (nonatomic, copy) NSString *folderName;
@end

@implementation NPNoteExport

- (NSString *)summary {
    NSUInteger exported = self.exportedFiles.count;
    NSUInteger total = exported + self.skippedNotes.count;
    NSString *count = exported == total ? [NSString stringWithFormat:@"%lu", (unsigned long)total] :
        [NSString stringWithFormat:@"%lu of %lu", (unsigned long)exported, (unsigned long)total];
    return [NSString stringWithFormat:@"Exported %@ %@ to “%@”.", count, total == 1 ? @"note" : @"notes", self.folderName];
}

- (NSString *)details {
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    if (self.skippedNotes.count) {
        [lines addObject:@"Skipped:"];
        [lines addObjectsFromArray:self.skippedNotes];
    }
    if (self.exportedFiles.count) {
        if (lines.count) [lines addObject:@""];
        [lines addObject:@"Exported:"];
        [lines addObjectsFromArray:[self.exportedFiles valueForKey:@"lastPathComponent"]];
    }
    return [lines componentsJoinedByString:@"\n"];
}

@end

static NPNote *CurrentNote(NPNote *note) {
    if (!note.needsFileRefresh || note.dirty || !note.filePath) return note;
    // Tabs that haven't been opened yet can be behind their files. Read the file without updating the tab.
    NPNote *current = [NPNote new];
    if ([current readFileFromURL:[NSURL fileURLWithPath:note.filePath] error:NULL] == NPFileReadFailed) return note;
    return [current.fileContentDigest isEqualToData:note.fileContentDigest] ? note : current;
}

static NSString *ExportFilename(NPNote *note) {
    BOOL formatted = NPHasMarkdownFormatting(note.formatting);
    if (!note.filePath) return NPSuggestedFilename(note.text, formatted ? @"md" : @"txt");
    NSString *name = note.filePath.lastPathComponent;
    if (!formatted || NPPathUsesMarkdown(name)) return name;
    return [name.stringByDeletingPathExtension stringByAppendingString:@".md"];
}

static NSString *NumberedFilename(NSString *filename, NSUInteger number) {
    if (number == 1) return filename;
    NSString *stem = filename.stringByDeletingPathExtension;
    NSString *ending = [NSString stringWithFormat:@" %lu", (unsigned long)number];
    if (filename.pathExtension.length) ending = [ending stringByAppendingFormat:@".%@", filename.pathExtension];
    NSUInteger endingLength = [ending lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
    while (stem.length && [stem lengthOfBytesUsingEncoding:NSUTF8StringEncoding] + endingLength > NPFilenameByteLimit) {
        stem = [stem substringToIndex:[stem rangeOfComposedCharacterSequenceAtIndex:stem.length - 1].location];
    }
    return [stem stringByAppendingString:ending];
}

static NSURL *WriteCopy(NSData *data, NSURL *folder, NSString *filename, NSError **error) {
    for (NSUInteger number = 1; ; number++) {
        NSURL *url = [folder URLByAppendingPathComponent:NumberedFilename(filename, number) isDirectory:NO];
        if ([url checkResourceIsReachableAndReturnError:NULL]) continue;
        NSError *writeError = nil;
        if ([data writeToURL:url options:NSDataWritingWithoutOverwriting error:&writeError]) return url;
        if (![writeError.domain isEqualToString:NSCocoaErrorDomain] || writeError.code != NSFileWriteFileExistsError) {
            // A full disk can leave an empty file behind.
            [NSFileManager.defaultManager removeItemAtURL:url error:NULL];
            *error = writeError;
            return nil;
        }
    }
}

NPNoteExport *NPExportNotes(NSArray<NPNote *> *notes, NSURL *folder, NPMarkdownTextMode preferredMode) {
    NSMutableArray<NSURL *> *exported = [NSMutableArray array];
    NSMutableArray<NSString *> *skipped = [NSMutableArray array];
    for (NPNote *openNote in notes) {
        NPNote *note = CurrentNote(openNote);
        NSString *filename = ExportFilename(note);
        NSError *error = nil;
        NSData *data = [note fileContentsForURL:[folder URLByAppendingPathComponent:filename isDirectory:NO]
                                  preferredMode:preferredMode savedText:NULL error:&error];
        NSURL *url = data ? WriteCopy(data, folder, filename, &error) : nil;
        if (url) [exported addObject:url];
        else [skipped addObject:[NSString stringWithFormat:@"%@: %@", filename, error.localizedDescription]];
    }
    NPNoteExport *result = [NPNoteExport new];
    result.exportedFiles = exported;
    result.skippedNotes = skipped;
    result.folderName = folder.lastPathComponent;
    return result;
}
