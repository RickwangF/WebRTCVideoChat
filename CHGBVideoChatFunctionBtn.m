//
//  CHGBVideoChatFunctionBtn.m

#import "CHGBVideoChatFunctionBtn.h"

@implementation CHGBVideoChatFunctionBtn

#pragma mark - Life Circle

- (void)layoutSubviews{
    [super layoutSubviews];
    if (self.imageView) {
        self.imageView.frame = CGRectMake((self.width - 64)*0.5, 0, 64, 64);
    }
    if (self.titleLabel) {
        self.titleLabel.textAlignment = NSTextAlignmentCenter;
        self.titleLabel.frame = CGRectMake(0, self.height - 14, self.width, 14);
    }
}

@end
