//
//  CHGBVideoChatAlertView.m

#import "CHGBVideoChatAlertView.h"
#import "UIView+Extension.h"

@import ViewGallery;

@interface CHGBVideoChatAlertView ()

@property (nonatomic, copy, nullable) void(^confirmBlock)(void);

@property (nonatomic, copy, nullable) void(^cancelBlock)(void);

@property (nonatomic, strong) UIView *containerView;

@property (nonatomic, strong) UILabel *titleLabel;

@property (nonatomic, strong) UILabel *descLabel;

@property (nonatomic, strong) UIButton *confirmBtn;

@property (nonatomic, strong) UIButton *cancelBtn;

@end


@implementation CHGBVideoChatAlertView

#pragma mark - Property

- (UIView *)containerView {
    if (!_containerView) {
        _containerView = [[UIView alloc] initWithFrame:CGRectMake(40, (screenH - 230)*0.5, screenW - 80, 220)];
        _containerView.backgroundColor = AppColor.surface;
        _containerView.layer.cornerRadius = 10;
        _containerView.clipsToBounds = YES;
        [self addSubview:_containerView];
    }
    return _containerView;
}

- (UILabel *)titleLabel {
    if (!_titleLabel) {
        _titleLabel = [[UILabel alloc] init];
        _titleLabel.text = @"提示";
        _titleLabel.textColor = AppColor.onSurface;
        _titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
        _titleLabel.textAlignment = NSTextAlignmentCenter;
        [self.containerView addSubview:_titleLabel];
    }
    return _titleLabel;
}

- (UILabel *)descLabel {
    if (!_descLabel) {
        _descLabel = [[UILabel alloc] init];
        _descLabel.text = @"在移动网络环境下会影响视频通话质量，并产生手机流量，确定继续？";
        _descLabel.textColor = UIColor.lightGrayColor;
        _descLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightRegular];
        _descLabel.numberOfLines = 0;
        _descLabel.textAlignment = NSTextAlignmentCenter;
        [self.containerView addSubview:_descLabel];
    }
    return _descLabel;
}

- (UIButton *)cancelBtn {
    if (!_cancelBtn) {
        _cancelBtn = [[UIButton alloc] init];
        [_cancelBtn setTitle:@"取消" forState:UIControlStateNormal];
        [_cancelBtn setTitleColor:AppColor.onSurface forState:UIControlStateNormal];
        _cancelBtn.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
        _cancelBtn.layer.borderColor = UIColor.lightGrayColor.CGColor;
        _cancelBtn.layer.borderWidth = 0.5;
        [_cancelBtn addTarget:self action:@selector(cancelBtnTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.containerView addSubview:_cancelBtn];
    }
    return _cancelBtn;
}

- (UIButton *)confirmBtn {
    if (!_confirmBtn) {
        _confirmBtn = [[UIButton alloc] init];
        [_confirmBtn setTitle:@"继续" forState:UIControlStateNormal];
        [_confirmBtn setTitleColor:[UIColor colorWithRed:58.0/255 green:90.0/255 blue:140.0/255 alpha:1.0] forState:UIControlStateNormal];
        _confirmBtn.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
        _confirmBtn.layer.borderColor = UIColor.lightGrayColor.CGColor;
        _confirmBtn.layer.borderWidth = 0.5;
        [_confirmBtn addTarget:self action:@selector(confirmBtnTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.containerView addSubview:_confirmBtn];
    }
    return _confirmBtn;
}

#pragma mark - Init

- (instancetype)init
{
    self = [super init];
    if (self) {
        self.backgroundColor = [UIColor colorWithWhite:0 alpha:0.6];
    }
    return self;
}

- (instancetype)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithWhite:0 alpha:0.6];
    }
    return self;
}

#pragma mark - Life Circle

- (void)layoutSubviews {
    [super layoutSubviews];
    self.titleLabel.frame = CGRectMake((self.containerView.width - 40)*0.5, 30, 40, 18);
    self.descLabel.frame = CGRectMake(25, self.titleLabel.maxY + 15, self.containerView.width - 50, 60);
    self.cancelBtn.frame = CGRectMake(0, self.containerView.height - 55, self.containerView.width / 2, 55);
    self.confirmBtn.frame = CGRectMake(self.cancelBtn.maxX - 0.5, self.containerView.height - 55, self.containerView.width / 2 + 0.5, 55);
}

#pragma mark - Method

+ (void)showWithComfirmBlock:(void (^)(void))confirmBlock CancelBlock:(void (^)(void))cancelBlock {
    CHGBVideoChatAlertView *view = [[CHGBVideoChatAlertView alloc] initWithFrame:CGRectMake(0, 0, screenW, screenH)];
    UIWindow *window = WindowSceneCoordinator.keyWindow;
    UIView *videoView = window.subviews.lastObject;
    [videoView addSubview:view];
    view.confirmBlock = [confirmBlock copy];
    view.cancelBlock = [cancelBlock copy];
    [view show];
}

- (void)show {
    [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        self.containerView.frame = CGRectMake(40, (screenH - 230)*0.5, screenW - 80, self.containerView.height);
    } completion:^(BOOL finished) {
        
    }];
}

- (void)hide {
    [UIView animateWithDuration:0.2 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        self.containerView.frame = CGRectMake(40, screenH, screenW - 80, self.containerView.height);
    } completion:^(BOOL finished) {
        [self removeFromSuperview];
    }];
}

#pragma mark - Action

- (void)confirmBtnTapped:(UIButton *)sender {
    if (_confirmBlock) {
        _confirmBlock();
    }
    [self hide];
}

- (void)cancelBtnTapped:(UIButton *)sender {
    if (_cancelBlock) {
        _cancelBlock();
    }
    [self hide];
}

@end
