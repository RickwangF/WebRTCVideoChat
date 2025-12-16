//
//  CHGBVideoChatActionContainerView.m

#import "CHGBVideoChatActionContainerView.h"

@implementation CHGBVideoChatActionContainerView


#pragma mark - Init

#pragma mark - Method

- (void)drawRect:(CGRect)rect {
    [super drawRect:rect];
    [AppColor.surface setFill];
    UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:rect byRoundingCorners:UIRectCornerTopLeft|UIRectCornerTopRight cornerRadii:CGSizeMake(15, 15)];
    [path fill];
}


@end
