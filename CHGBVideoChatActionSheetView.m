//
//  CHGBVideoChatActionSheetView.m

#import "CHGBVideoChatActionSheetView.h"
#import "UIView+Extension.h"
#import "CHGBVideoChatActionContainerView.h"

@import ViewGallery;

@interface CHGBVideoChatActionSheetView ()

@property (nonatomic, copy, nullable) void(^videoChatBtnBlock)(void);

@property (nonatomic, copy, nullable) void(^voiceChatBtnBlock)(void);

@property (nonatomic, copy, nullable) void(^cancelBtnBlock)(void);

@property (nonatomic, strong) CHGBVideoChatActionContainerView *containerView;

@property (nonatomic, strong) UIButton *videoChatBtn;

@property (nonatomic, strong) UIButton *voiceChatBtn;

@property (nonatomic, strong) UIView *separator;

@property (nonatomic, strong) UIView *line;

@property (nonatomic, strong) UIButton *cancelBtn;

@property (nonatomic, strong) UITapGestureRecognizer *tapGesture;

@end

@implementation CHGBVideoChatActionSheetView

#pragma mark - Property

- (UIButton *)videoChatBtn {
    if (!_videoChatBtn) {
        _videoChatBtn = [[UIButton alloc] initWithFrame:CGRectZero];
        [_videoChatBtn setImage:[UIImage imageNamed:@"video_chat_item_one"] forState:UIControlStateNormal];
        [_videoChatBtn setTitle:@"视频通话（Beta）" forState:UIControlStateNormal];
        [_videoChatBtn setTitleColor:AppColor.onSurface forState:UIControlStateNormal];
        _videoChatBtn.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
        [_videoChatBtn addTarget:self action:@selector(videoChatBtnTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.containerView  addSubview:_videoChatBtn];
    }
    return _videoChatBtn;
}

- (UIView *)line {
    if (!_line) {
        _line = [[UIView alloc] initWithFrame:CGRectZero];
        _line.backgroundColor = AppColor.separator;
        [self.containerView addSubview:_line];
    }
    return _line;
}

- (UIButton *)voiceChatBtn {
    if (!_voiceChatBtn) {
        _voiceChatBtn = [[UIButton alloc] initWithFrame:CGRectZero];
        [_voiceChatBtn setImage:[UIImage imageNamed:@"voice_chat_item_two"] forState:UIControlStateNormal];
        [_voiceChatBtn setTitle:@"语音通话（Beta）" forState:UIControlStateNormal];
        [_voiceChatBtn setTitleColor:AppColor.onSurface forState:UIControlStateNormal];
        _voiceChatBtn.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
        [_voiceChatBtn addTarget:self action:@selector(voiceChatBtnTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.containerView  addSubview:_voiceChatBtn];
    }
    return _voiceChatBtn;
}

- (UIView *)separator {
    if (!_separator) {
        _separator = [[UIView alloc] initWithFrame:CGRectZero];
        _separator.backgroundColor = AppColor.background;
        [self.containerView addSubview:_separator];
    }
    return _separator;
}

- (UIButton *)cancelBtn {
    if (!_cancelBtn) {
        _cancelBtn = [[UIButton alloc] initWithFrame:CGRectZero];
        [_cancelBtn setTitle:@"取消" forState:UIControlStateNormal];
        [_cancelBtn setTitleColor:AppColor.onSurface forState:UIControlStateNormal];
        _cancelBtn.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
        [_cancelBtn addTarget:self action:@selector(cancelBtnTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.containerView addSubview:_cancelBtn];
    }
    return _cancelBtn;
}

- (CHGBVideoChatActionContainerView *)containerView{
    if (!_containerView) {
        CGFloat height = 175 + HEIGHT_HomeBar;
        _containerView = [[CHGBVideoChatActionContainerView alloc] initWithFrame:CGRectMake(0, screenH, screenW, height)];
        _containerView.backgroundColor = AppColor.surface;
        [self addSubview:_containerView];
    }
    return _containerView;
}

- (UITapGestureRecognizer *)tapGesture {
    if (!_tapGesture) {
        _tapGesture = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapGestureRecognized:)];
    }
    return _tapGesture;
}

#pragma mark - Init

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithWhite:0 alpha:0.6];
        [self addGestureRecognizer:self.tapGesture];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        self.backgroundColor = [UIColor colorWithWhite:0 alpha:0.6];
        [self addGestureRecognizer:self.tapGesture];
    }
    return self;
}

#pragma mark - Life Circle

- (void)layoutSubviews {
    [super layoutSubviews];
    self.videoChatBtn.frame = CGRectMake(0, 0, screenW, 55);
    self.line.frame = CGRectMake(0, self.videoChatBtn.maxY, screenW, 1);
    self.voiceChatBtn.frame = CGRectMake(0, self.line.maxY, screenW, 55);
    self.separator.frame = CGRectMake(0, self.voiceChatBtn.maxY, screenW, 10);
    self.cancelBtn.frame = CGRectMake(0, self.separator.maxY, screenW, 55);
}

#pragma mark - Action

- (void)videoChatBtnTapped:(UIButton *)sender {
    if (_videoChatBtnBlock) {
        _videoChatBtnBlock();
    }
    [self hide];
}

- (void)voiceChatBtnTapped:(UIButton *)sender {
    if (_voiceChatBtnBlock) {
        _voiceChatBtnBlock();
    }
    [self hide];
}

- (void)cancelBtnTapped:(UIButton *)sender {
    if (_cancelBtnBlock) {
        _cancelBtnBlock();
    }
    [self hide];
}

#pragma mark - Method

+ (void)showWithVideoChatBlock:(void (^)(void))videoChatBlock voiceChatBlock:(void (^)(void))voiceChatBlock cancelBlock:(void (^)(void))cancelBlock{
    CHGBVideoChatActionSheetView *view = [[CHGBVideoChatActionSheetView alloc] initWithFrame:CGRectMake(0, 0, screenW, screenH)];
    UIViewController *vc = [self findCurrentController];
    [vc.view addSubview:view];
    view.videoChatBtnBlock = [videoChatBlock copy];
    view.voiceChatBtnBlock = [voiceChatBlock copy];
    view.cancelBtnBlock = [cancelBlock copy];
    [view show];
}

#pragma mark - Private Method

- (void)show {
    [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        self.containerView.frame = CGRectMake(0, screenH - self.containerView.height, screenW, self.containerView.height);
    } completion:^(BOOL finished) {
        
    }];
}

- (void)hide {
    [UIView animateWithDuration:0.2 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        self.containerView.frame = CGRectMake(0, screenH, screenW, self.containerView.height);
    } completion:^(BOOL finished) {
        [self removeFromSuperview];
    }];
}

+ (UIViewController *)getRootViewController{
    UIWindow* window = WindowSceneCoordinator.keyWindow;
    NSAssert(window, @"The window is empty");
    return window.rootViewController;
}

+ (UIViewController *)findCurrentController{
    
    UIViewController* currentViewController = [self getRootViewController];

    BOOL loopFind = YES;
    while (loopFind) {
        if (currentViewController.presentedViewController) {
            currentViewController = currentViewController.presentedViewController;
        } else {
            if ([currentViewController isKindOfClass:[UINavigationController class]]) {
                currentViewController = ((UINavigationController *)currentViewController).visibleViewController;
            } else if ([currentViewController isKindOfClass:[UITabBarController class]]) {
                currentViewController = ((UITabBarController* )currentViewController).selectedViewController;
            } else {
                break;
            }
        }
    }
    
    return currentViewController;
}

#pragma mark - Action

- (void)tapGestureRecognized:(UITapGestureRecognizer *)sender {
    [self hide];
}

@end
