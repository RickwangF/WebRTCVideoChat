//
//  CHGBVideoChatTimeLabel.h

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface CHGBVideoChatTimeLabel : UIView

- (void)setLabelFont:(UIFont *)font;

- (void)setLabelTextColor:(UIColor *)color;

- (void)setText:(NSString *)text;

- (void)setStyleTight:(BOOL)tight;

- (void)startCount;

- (NSString *)getChatTimeString;

- (NSInteger)getChatTimeSeconds;

- (void)setChatTimeValue:(NSInteger)time;

- (void)stopCount;

@end

NS_ASSUME_NONNULL_END
