//
//  CHGBVideoChatSmallWindowView.m

#import "CHGBVideoChatBorderView.h"

@implementation CHGBVideoChatBorderView

#pragma mark - Property

- (void)setPosition:(NSInteger)position {
    _position = position;
    [self setNeedsDisplayInRect:self.bounds];
}

#pragma mark - Init

- (instancetype)init
{
    self = [super init];
    self.backgroundColor = AppColor.surface;
    if (self) {
        _position = 1;
    }
    return self;
}

- (instancetype)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    self.backgroundColor = AppColor.surface;
    if (self) {
        _position = 1;
    }
    return self;
}

#pragma mark - Method

- (void)drawRect:(CGRect)rect {
    [super drawRect:rect];
    [[UIColor colorWithWhite:1.0 alpha:0.5] setFill];
    [[UIColor colorWithWhite:0.0 alpha:0.1] setStroke];
    UIBezierPath *path;
    UIBezierPath *strokePath;
    
    switch (_position) {
        case -1:
        {
            path = [UIBezierPath bezierPathWithRoundedRect:rect
                                         byRoundingCorners:UIRectCornerTopRight|UIRectCornerBottomRight
                                               cornerRadii:CGSizeMake(14, 14)];
            strokePath = [UIBezierPath bezierPathWithRoundedRect:rect
                                               byRoundingCorners:UIRectCornerTopRight|UIRectCornerBottomRight
                                                     cornerRadii:CGSizeMake(14, 14)];
        }
            break;
        case 0:
        {
            path = [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:14];
            strokePath = [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:14];
        }
            break;
        case 1:
        {
            path = [UIBezierPath bezierPathWithRoundedRect:rect
                                         byRoundingCorners:UIRectCornerTopLeft|UIRectCornerBottomLeft
                                               cornerRadii:CGSizeMake(14, 14)];
            strokePath = [UIBezierPath bezierPathWithRoundedRect:rect
                                               byRoundingCorners:UIRectCornerTopLeft|UIRectCornerBottomLeft
                                                     cornerRadii:CGSizeMake(14, 14)];
        }
            break;
        default:
            break;
    }
    
    [path fill];
    strokePath.lineWidth = 1;
    [strokePath stroke];
}

@end
