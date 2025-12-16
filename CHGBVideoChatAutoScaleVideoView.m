//
//  CHGBVideoChatAutoScaleVideoView.m

#import "CHGBVideoChatAutoScaleVideoView.h"

@interface CHGBVideoChatAutoScaleVideoView ()

/// 原始的bounds大小
@property (nonatomic, assign) CGRect originBounds;

/// 原始的bounds对应的size大小
@property (nonatomic, assign) CGSize originSize;

/// 原始的bounds对应的高宽比例
@property (nonatomic, assign) double originRatio;

/// 画面尺寸的高宽比例，原始的高宽比例是16/9
@property (nonatomic, assign) double sizeRatio;

@end

@implementation CHGBVideoChatAutoScaleVideoView

#pragma mark - Property

- (RTCEAGLVideoView *)contentView {
    if (!_contentView) {
        _contentView = [[RTCEAGLVideoView alloc] initWithFrame:self.bounds];
    }
    return _contentView;
}

#pragma mark - Init

- (instancetype)init
{
    self = [super init];
    if (self) {
        self.frame = CGRectMake(0, 0, kScreenWidth, kScreenHeight);
        _originBounds = self.bounds;
        _originSize = CGSizeMake(kScreenWidth, kScreenHeight);
        _originRatio = self.bounds.size.height / self.bounds.size.width;
        _sizeRatio = 16.0/9;
        self.clipsToBounds = YES;
        [self addSubview:self.contentView];
    }
    return self;
}

- (instancetype)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        _originBounds = self.bounds;
        _originSize = self.bounds.size;
        _originRatio = self.bounds.size.height / self.bounds.size.width;
        _sizeRatio = 16.0/9;
        self.clipsToBounds = YES;
        [self addSubview:self.contentView];
    }
    return self;
}

#pragma mark - Life Circle

- (void)layoutSubviews {
    [super layoutSubviews];
    // 如果frame发生了变化，检查画面的高宽比例和frame的高宽比例是否一致，不一致进行调整
    if (self.bounds.size.width != _originBounds.size.width || self.bounds.size.height != _originBounds.size.height ) {
        _originBounds = self.bounds;
        _originRatio = self.bounds.size.height / self.bounds.size.width;
        self.contentView.frame = _originBounds;
        
        if (_originRatio != _sizeRatio) {
            if (_sizeRatio >= _originRatio) { // 如果画面的高宽比例比现在的frame高宽比例大，说明画面在同等宽度下更高
                CGFloat targetHeight = _sizeRatio * self.width;
                CGFloat y = (targetHeight - self.height) * -0.5;
                self.contentView.frame = CGRectMake(0, y, self.width, targetHeight);
            } else { // 如果画面的高宽比例比现在的frame高宽比例小，同样的宽度下无法撑满高度，要更宽的宽度来保证画面不拉伸
                CGFloat targetWidth =  self.height / _sizeRatio;
                CGFloat x = (targetWidth - self.width) * -0.5;
                self.contentView.frame = CGRectMake(x, 0, targetWidth, self.height);
            }
        }
        NSLog(@"video view layoutSubViews contentView frame is %@", NSStringFromCGRect(self.contentView.frame));
    }
}

#pragma mark - Method
/**
 * 画面的尺寸变化调用的方法
 * 计算画面的高宽比例
 * 如果画面的高小于当前frame的高，说明必须要撑开画面：
 * 首先计算出画面比例下的目标宽度，如果目标宽度小于frame宽度，强行让画面充满屏幕宽度，高度多余的地方撑出frame外部，content居中显示
 * 如果目标宽度够宽了，撑满屏幕的高，多余的宽度超出屏幕，content居中显示
 * 如果画面的高大于当前frame的高：
 * 画面的高宽比例大于frame的高宽比例，说明要保持画面不拉伸，高度多撑出屏幕，保证content居中显示
 * 如果画面的高宽比例小于frame的高宽比例，说明要撑满屏幕高度，需要等多的宽度，保证content居中显示
 */
- (void)videoSizeChanged:(CGSize)size {
    if (size.height == 0 || size.width == 0) {
        return;
    }
    
    if (size.width == _originSize.width && size.height == _originSize.height) {
        return;
    }
    
    _originSize = size;
    
    CGFloat width = self.bounds.size.width;
    CGFloat height = self.bounds.size.height;
    
    _sizeRatio = size.height / size.width; // 19.5 / 9
    double boundsRatio = height / width;       //  16 / 9
    NSLog(@"size ratio is %f", _sizeRatio);
    
    if (size.height <= height) {
        CGFloat targetWidth =  height / _sizeRatio;
        if (targetWidth < width) {
            targetWidth = width;
            CGFloat targetHeight = targetWidth * _sizeRatio;
            CGFloat y = (targetHeight - height) * -0.5;
            self.contentView.frame = CGRectMake(0, y, width, targetHeight);
        } else {
            CGFloat x = (targetWidth - width) * -0.5;
            self.contentView.frame = CGRectMake(x, 0, targetWidth, height);
        }
    } else {
        if (_sizeRatio >= boundsRatio) {
            CGFloat targetHeight = _sizeRatio * width;
            CGFloat y = (targetHeight - height) * -0.5;
            self.contentView.frame = CGRectMake(0, y, width, targetHeight);
        } else {
            CGFloat targetWidth =  height / _sizeRatio;
            CGFloat x = (targetWidth - width) * -0.5;
            self.contentView.frame = CGRectMake(x, 0, targetWidth, height);
        }
    }
    NSLog(@"video view frame changed with size %@ and frame is %@", NSStringFromCGSize(size), NSStringFromCGRect(self.contentView.frame));
}

@end
