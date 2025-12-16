//
//  CHGBVideoChatView.m

#import "CHGBVideoChatView.h"
#import "CHGBVideoChatFunctionBtn.h"
#import "CHGBVideoChatTimeLabel.h"
#import "CHGBVideoChatUserInviteView.h"
#import "CHGBVideoChatBorderView.h"
#import "CHGBVideoChatVoiceWindowView.h"
#import "CHGBVideoChatAutoScaleVideoView.h"
#import "CHGBVIdeoChatAlertTool.h"
#import "CHGBVideoChatAlertView.h"
#import "GBServiceMessageModel.h"
#import "GBIMNetTool.h"
#import "UIImageView+WebCacheTform.h"

@import Gobelieve;
@import ViewGallery;

@interface CHGBVideoChatView ()<RTCVideoViewDelegate, UIGestureRecognizerDelegate>

/// 通话邀请方IMUID
@property (nonatomic, copy) NSString *sourceUID;

/// 通话接听方IMUID
@property (nonatomic, copy) NSString *targetUID;

/// 音视频通话的类型
@property (nonatomic, assign) WebRTCChatType chatType;

/// 音视频通话的状态
@property (nonatomic, assign) WebRTCVideoChatStatus status;

/// 是否是发起方的标志
@property (nonatomic, assign) BOOL isSource;

/// 是否是接听方的标志
@property (nonatomic, assign) BOOL isTarget;

/// 小窗时根据贴边效果自动变化圆角的边框视图
@property (nonatomic, strong) CHGBVideoChatBorderView *borderView;

/// 显示远程视频流的视图
@property (nonatomic, strong) CHGBVideoChatAutoScaleVideoView *remoteVideoView;

/// 毛玻璃视图
@property (nonatomic, strong) UIVisualEffectView *veView;

/// 显示对方头像的背景视图
@property (nonatomic, strong) UIImageView *bgImageView;

/// 承载所有UIControl的透明视图，方便对UIControl的管理
@property (nonatomic, strong) UIView *containerView;

/// 显示本地视频的视图
@property (nonatomic, strong) CHGBVideoChatAutoScaleVideoView *localVideoView;

/// 本地视频的尺寸
@property (nonatomic, assign) CGSize localVideoSize;

/// 顶部黑色渐变的视图
@property (nonatomic, strong) UIView *topLayerView;

/// 底部黑色渐变的视图
@property (nonatomic, strong) UIView *bottomLayerView;

/// 显示对方用户信息的视图
@property (nonatomic, strong) CHGBVideoChatUserInviteView *userInviteView;

/// 缩小按钮
@property (nonatomic, strong) UIButton *shrinkBtn;

/// 接听方的通话取消按钮
@property (nonatomic, strong) CHGBVideoChatFunctionBtn *cancelBtn;

/// 切到音频通话的按钮，也是接听方切到音频接听的按钮
@property (nonatomic, strong) CHGBVideoChatFunctionBtn *switchAudioBtn;

/// 接听方的接听按钮
@property (nonatomic, strong) CHGBVideoChatFunctionBtn *pickUpBtn;

/// 接听方的拒绝按钮
@property (nonatomic, strong) CHGBVideoChatFunctionBtn *declineBtn;

/// 静音按钮
@property (nonatomic, strong) CHGBVideoChatFunctionBtn *muteBtn;

/// 扬声器按钮
@property (nonatomic, strong) CHGBVideoChatFunctionBtn *speakerBtn;

/// 挂断按钮
@property (nonatomic, strong) CHGBVideoChatFunctionBtn *hangupBtn;

/// 切换摄像头按钮
@property (nonatomic, strong) CHGBVideoChatFunctionBtn *switchCameraBtn;

/// 显示通话时长的按钮
@property (nonatomic, strong) CHGBVideoChatTimeLabel *chatTimeLabel;

/// 小窗状态下显示等待接听等字样的提示Label
@property (nonatomic, strong) UILabel *swTipLabel;

/// 白色字体的提示Label，显示网络信息
@property (nonatomic, strong) UILabel *alertLabel;

/// 黑色背景，白色字体的Button，显示通话的各种提示信息
@property (nonatomic, strong) UIButton *keyAlertBtn;

/// 音频通话小窗时显示的视图
@property (nonatomic, strong) CHGBVideoChatVoiceWindowView *voiceWindowView;

/// 单击手势
@property (nonatomic, strong) UITapGestureRecognizer *tapGesture;

/// 小窗时的拖动手势
@property (nonatomic, strong) UIPanGestureRecognizer *panGesture;

/// 是否正常显示远程视频，即远程视频视图全屏，本地视频视图小屏
@property (nonatomic, assign) BOOL isRemoteNormal;

/// 是否使用扬声器播放视频
@property (nonatomic, assign) BOOL isSpeaker;

/// 是否静音状态
@property (nonatomic, assign) BOOL isMute;

/// 是否小窗状态
@property (nonatomic, assign) BOOL isSmall;

/// 是否使用前置摄像头
@property (nonatomic, assign) BOOL isFrontCamera;

/// IM的会话信息
@property (nonatomic, strong) Conversation *conversation;

/// 是否隐藏了控制聊天的UIControl等控件
@property (nonatomic, assign) BOOL isHidingControls;

/// 隐藏UIControl控件的计时器名称
@property (nonatomic, copy) NSString *hideControlsTimerName;

@end

@implementation CHGBVideoChatView

#pragma mark - Property

- (CHGBVideoChatBorderView *)borderView {
    if (!_borderView) {
        _borderView = [[CHGBVideoChatBorderView alloc] init];
    }
    return _borderView;
}

- (UITapGestureRecognizer *)tapGesture {
    if (!_tapGesture) {
        _tapGesture = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapGestureRecognized:)];
    }
    return _tapGesture;
}

- (UIPanGestureRecognizer *)panGesture {
    if (!_panGesture) {
        _panGesture = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(panGestureRecognized:)];
    }
    return _panGesture;
}

- (UIView *)topLayerView{
    if (!_topLayerView) {
        _topLayerView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, screenW, CH_StatusBarHeight + 44)];
        CAGradientLayer *layer = [CAGradientLayer layer];
        layer.frame = _topLayerView.bounds;
        layer.colors = @[(__bridge id)CH_HexColor(@"#000000", 0.5).CGColor, (__bridge id)CH_HexColor(@"#000000", 0).CGColor];
        layer.startPoint = CGPointMake(0.5, 0);
        layer.endPoint = CGPointMake(0.5, 1);
        [_topLayerView.layer insertSublayer:layer atIndex:0];
        [self.containerView addSubview:_topLayerView];
    }
    return _topLayerView;
}

- (UIView *)bottomLayerView{
    if (!_bottomLayerView) {
        _bottomLayerView = [[UIView alloc] initWithFrame:CGRectMake(0, screenH - HEIGHT_HomeBar, screenW, HEIGHT_HomeBar)];
        CAGradientLayer *layer = [CAGradientLayer layer];
        layer.frame = _bottomLayerView.bounds;
        layer.colors = @[(__bridge id)CH_HexColor(@"#000000", 0.5).CGColor, (__bridge id)CH_HexColor(@"#000000", 0).CGColor];
        layer.startPoint = CGPointMake(0.5, 1);
        layer.endPoint = CGPointMake(0.5, 0);
        [_bottomLayerView.layer insertSublayer:layer atIndex:0];
        [self.containerView addSubview:_bottomLayerView];
    }
    return _bottomLayerView;
}

- (UIView *)containerView {
    if (!_containerView) {
        _containerView = [[UIView alloc] initWithFrame:self.bounds];
        _containerView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0];
        [self addSubview:_containerView];
    }
    return _containerView;
}

- (CHGBVideoChatAutoScaleVideoView *)remoteVideoView{
    if (!_remoteVideoView) {
        _remoteVideoView = [[CHGBVideoChatAutoScaleVideoView alloc] initWithFrame:self.bounds];
        _remoteVideoView.contentMode = UIViewContentModeScaleAspectFill;
        _remoteVideoView.backgroundColor = CH_HexColor(@"#070c10", 1.0);
        _remoteVideoView.contentView.delegate = self;
        [self addSubview:_remoteVideoView];
    }
    return _remoteVideoView;
}

- (UIImageView *)bgImageView {
    if (!_bgImageView) {
        _bgImageView = [[UIImageView alloc] initWithFrame:self.bounds];
        _bgImageView.backgroundColor = AppColor.onSurface;
        _bgImageView.contentMode = UIViewContentModeScaleAspectFill;
        [self addSubview:_bgImageView];
    }
    return _bgImageView;
}

- (UIVisualEffectView *)veView{
    if (!_veView) {
        _veView = [[UIVisualEffectView alloc] initWithFrame:self.bounds];
        UIBlurEffect *blurEffect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleExtraLight];
        _veView.effect = blurEffect;
        [self addSubview:_veView];
    }
    return _veView;
}

- (CHGBVideoChatAutoScaleVideoView *)localVideoView{
    if (!_localVideoView) {
        _localVideoView = [[CHGBVideoChatAutoScaleVideoView alloc] initWithFrame:CGRectMake(self.bounds.size.width - 90, 44, 90, 160)];
        _localVideoView.contentMode = UIViewContentModeScaleAspectFill;
        _localVideoView.contentView.transform = CGAffineTransformMakeScale(-1.0, 1.0);
        _localVideoView.backgroundColor = CH_HexColor(@"#070c10", 1.0);
        [self addSubview:_localVideoView];
    }
    return _localVideoView;
}

- (UIButton *)shrinkBtn{
    if (!_shrinkBtn) {
        _shrinkBtn = [[UIButton alloc] initWithFrame:CGRectZero];
        [_shrinkBtn setImage:[UIImage imageNamed:@"video_shrink"] forState:UIControlStateNormal];
        [_shrinkBtn addTarget:self action:@selector(shrinkBtnTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.containerView addSubview:_shrinkBtn];
    }
    return _shrinkBtn;
}

- (CHGBVideoChatFunctionBtn *)cancelBtn{
    if (!_cancelBtn) {
        _cancelBtn = [[CHGBVideoChatFunctionBtn alloc] initWithFrame:CGRectZero];
        [_cancelBtn setTitle:@"取消" forState:UIControlStateNormal];
        [_cancelBtn setTitleColor:AppColor.surface forState:UIControlStateNormal];
        _cancelBtn.titleLabel.font = [UIFont systemFontOfSize:12];
        [_cancelBtn setImage:[UIImage imageNamed:@"video_chat_cancel"] forState:UIControlStateNormal];
        [_cancelBtn addTarget:self action:@selector(cancelBtnTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.containerView addSubview:_cancelBtn];
    }
    return _cancelBtn;
}

- (CHGBVideoChatFunctionBtn *)switchAudioBtn{
    if (!_switchAudioBtn) {
        _switchAudioBtn = [[CHGBVideoChatFunctionBtn alloc] initWithFrame:CGRectZero];
        [_switchAudioBtn setImage:[UIImage imageNamed:@"video_chat_switch"] forState:UIControlStateNormal];
        if (_isTarget && _chatType == WebRTCChatTypeVideo) {
            [_switchAudioBtn setTitle:@"切到语音接听" forState:UIControlStateNormal];
        } else {
            [_switchAudioBtn setTitle:@"切到语音通话" forState:UIControlStateNormal];
        }
        [_switchAudioBtn setTitleColor:AppColor.surface forState:UIControlStateNormal];
        _switchAudioBtn.titleLabel.font = [UIFont systemFontOfSize:12];
        [_switchAudioBtn addTarget:self action:@selector(switchAudioBtnTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.containerView addSubview:_switchAudioBtn];
    }
    return _switchAudioBtn;
}

- (CHGBVideoChatUserInviteView *)userInviteView{
    if (!_userInviteView) {
        _userInviteView = [[CHGBVideoChatUserInviteView alloc] initWithIsSource:_isSource Type:_chatType];
        [self.containerView addSubview:_userInviteView];
    }
    return _userInviteView;
}

- (CHGBVideoChatFunctionBtn *)pickUpBtn{
    if (!_pickUpBtn) {
        _pickUpBtn = [[CHGBVideoChatFunctionBtn alloc] initWithFrame:CGRectZero];
        if (_chatType == WebRTCChatTypeVideo) {
            [_pickUpBtn setImage:[UIImage imageNamed:@"video_chat_pickup"] forState:UIControlStateNormal];
        } else {
            [_pickUpBtn setImage:[UIImage imageNamed:@"audio_chat_pickup"] forState:UIControlStateNormal];
        }
        [_pickUpBtn setTitle:@"接听" forState:UIControlStateNormal];
        [_pickUpBtn setTitleColor:AppColor.surface forState:UIControlStateNormal];
        _pickUpBtn.titleLabel.font = [UIFont systemFontOfSize:12];
        [_pickUpBtn addTarget:self action:@selector(pickUpBtnTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.containerView addSubview:_pickUpBtn];
    }
    return _pickUpBtn;
}

- (CHGBVideoChatFunctionBtn *)declineBtn{
    if (!_declineBtn) {
        _declineBtn = [[CHGBVideoChatFunctionBtn alloc] initWithFrame:CGRectZero];
        [_declineBtn setImage:[UIImage imageNamed:@"video_chat_cancel"] forState:UIControlStateNormal];
        [_declineBtn setTitle:@"拒绝" forState:UIControlStateNormal];
        [_declineBtn setTitleColor:AppColor.surface forState:UIControlStateNormal];
        _declineBtn.titleLabel.font = [UIFont systemFontOfSize:12];
        [_declineBtn addTarget:self action:@selector(declineBtnTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.containerView addSubview:_declineBtn];
    }
    return _declineBtn;
}

- (CHGBVideoChatFunctionBtn *)hangupBtn{
    if (!_hangupBtn) {
        _hangupBtn = [[CHGBVideoChatFunctionBtn alloc] initWithFrame:CGRectZero];
        [_hangupBtn setImage:[UIImage imageNamed:@"video_chat_cancel"] forState:UIControlStateNormal];
        [_hangupBtn setTitle:@"挂断" forState:UIControlStateNormal];
        [_hangupBtn setTitleColor:AppColor.surface forState:UIControlStateNormal];
        _hangupBtn.titleLabel.font = [UIFont systemFontOfSize:12];
        [_hangupBtn addTarget:self action:@selector(hangupBtnTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.containerView addSubview:_hangupBtn];
    }
    return _hangupBtn;
}

- (CHGBVideoChatFunctionBtn *)switchCameraBtn{
    if (!_switchCameraBtn) {
        _switchCameraBtn = [[CHGBVideoChatFunctionBtn alloc] initWithFrame:CGRectZero];
        [_switchCameraBtn setImage:[UIImage imageNamed:@"video_chat_camera_switch"] forState:UIControlStateNormal];
        [_switchCameraBtn setTitle:@"切换摄像头" forState:UIControlStateNormal];
        [_switchCameraBtn setTitleColor:AppColor.surface forState:UIControlStateNormal];
        _switchCameraBtn.titleLabel.font = [UIFont systemFontOfSize:12];
        [_switchCameraBtn addTarget:self action:@selector(switchCameraBtnTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.containerView addSubview:_switchCameraBtn];
    }
    return _switchCameraBtn;
}

- (CHGBVideoChatFunctionBtn *)muteBtn{
    if (!_muteBtn) {
        _muteBtn = [[CHGBVideoChatFunctionBtn alloc] initWithFrame:CGRectZero];
        [_muteBtn setImage:[UIImage imageNamed:@"video_chat_mute"] forState:UIControlStateNormal];
        [_muteBtn setImage:[UIImage imageNamed:@"video_chat_mute_on"] forState:UIControlStateSelected];
        [_muteBtn setTitle:@"静音" forState:UIControlStateNormal];
        [_muteBtn setTitleColor:AppColor.surface forState:UIControlStateNormal];
        _muteBtn.titleLabel.font = [UIFont systemFontOfSize:12];
        [_muteBtn addTarget:self action:@selector(muteBtnTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.containerView addSubview:_muteBtn];
    }
    return _muteBtn;
}

- (CHGBVideoChatFunctionBtn *)speakerBtn{
    if (!_speakerBtn) {
        _speakerBtn = [[CHGBVideoChatFunctionBtn alloc] initWithFrame:CGRectZero];
        [_speakerBtn setImage:[UIImage imageNamed:@"video_chat_speaker_off"] forState:UIControlStateNormal];
        [_speakerBtn setImage:[UIImage imageNamed:@"video_chat_speaker_on"] forState:UIControlStateSelected];
        [_speakerBtn setTitle:@"免提" forState:UIControlStateNormal];
        [_speakerBtn setTitleColor:AppColor.surface forState:UIControlStateNormal];
        _speakerBtn.titleLabel.font = [UIFont systemFontOfSize:12];
        [_speakerBtn addTarget:self action:@selector(speakerBtnTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.containerView addSubview:_speakerBtn];
    }
    return _speakerBtn;
}

- (CHGBVideoChatTimeLabel *)chatTimeLabel {
    if (!_chatTimeLabel) {
        _chatTimeLabel = [[CHGBVideoChatTimeLabel alloc] init];
        [_chatTimeLabel setChatTimeValue:1];
        [_chatTimeLabel setHidden:YES];
        [self.containerView addSubview:_chatTimeLabel];
    }
    return _chatTimeLabel;
}

- (UILabel *)alertLabel {
    if (!_alertLabel) {
        _alertLabel = [[UILabel alloc] init];
        _alertLabel.textColor = AppColor.surface;
        _alertLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
        _alertLabel.textAlignment = NSTextAlignmentCenter;
        [_alertLabel setHidden:YES];
        [self addSubview:_alertLabel];
    }
    return _alertLabel;
}

- (UILabel *)swTipLabel {
    if (!_swTipLabel) {
        _swTipLabel = [[UILabel alloc] init];
        _swTipLabel.textColor = AppColor.surface;
        _swTipLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
        _swTipLabel.textAlignment = NSTextAlignmentCenter;
        _swTipLabel.text = @"等待接听";
        [self addSubview:_swTipLabel];
    }
    return _swTipLabel;
}

- (UIButton *)keyAlertBtn {
    if (!_keyAlertBtn) {
        _keyAlertBtn = [[UIButton alloc] init];
        _keyAlertBtn.backgroundColor = [UIColor colorWithWhite:0 alpha:0.6];
        _keyAlertBtn.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
        _keyAlertBtn.titleLabel.textAlignment = NSTextAlignmentCenter;
        [_keyAlertBtn setTitleColor:AppColor.surface forState:UIControlStateNormal];
        [_keyAlertBtn setTitleEdgeInsets:UIEdgeInsetsMake(7, 8, 7, 8)];
        _keyAlertBtn.layer.cornerRadius = 5;
        _keyAlertBtn.clipsToBounds = YES;
        [_keyAlertBtn setHidden:YES];
        [self addSubview:_keyAlertBtn];
    }
    return _keyAlertBtn;
}

- (CHGBVideoChatVoiceWindowView *)voiceWindowView {
    if (!_voiceWindowView) {
        _voiceWindowView = [[CHGBVideoChatVoiceWindowView alloc] init];
    }
    return _voiceWindowView;
}

- (NSString *)hideControlsTimerName {
    if (!_hideControlsTimerName) {
        _hideControlsTimerName = [@"hideControls" copy];
    }
    return _hideControlsTimerName;
}

#pragma mark - Init

- (instancetype)initWithSourceUID:(NSString *)sourceUID TargetUID:(NSString *)targetUID ChatType:(WebRTCChatType)chatType{
    self = [super init];
    if (self) {
        _sourceUID = sourceUID;
        _targetUID = targetUID;
        _chatType = chatType;
        self.frame = CGRectMake(0, -kScreenHeight, kScreenWidth, kScreenHeight);
        [self initProperty];
        if (_isSource) {// 判断角色获取通话对方的信息，用来展示用户信息视图
            [self getConversationWithTargetID:targetUID.longLongValue];
        } else {
            [self getConversationWithTargetID:sourceUID.longLongValue];
        }
        [self initView];
    }
    return self;
}

// 根据IMUID获取和对方通话的会话数据
- (void)getConversationWithTargetID:(int64_t)targetID {
    Conversation *con = [[SQLConversationDB instance] getConversationWithTargetUid:targetID];
    if (con != nil) {
        _conversation = con;
    } else {
        [[GBIMNetTool sharedTool] getLocalUserInfoWithUserName:@"" uid:targetID controller:nil complete:^(GBServiceUserInfoModel * _Nullable model, NSString * _Nonnull msg, NSInteger code) {
            self.conversation = [[Conversation alloc] init];
            [self.conversation setName:model.nickname];
            [self.conversation setAvatarURL:model.avatar];
            [self.userInviteView setConversation:self.conversation];
        }];
    }
}


/**
 * 初始化视图的各种属性
 * 默认在音频通话时使用听筒，视频通话时使用扬声器，默认使用前置摄像头
 */
- (void)initProperty {
    self.backgroundColor = CH_HexColor(@"#070c10", 1);
    NSString *localUid = [CHGBSignatureModel localSignatureModel].uid;
    _isSource = [localUid isEqualToString:_sourceUID];
    _isTarget = !_isSource;
    _status = WebRTCVideoChatStatusInviting;
    if (_chatType == WebRTCChatTypeAudio) {
        _isSpeaker = NO;
    } else {
        _isSpeaker = YES;
    }
    _isMute = NO;
    _isSmall = NO;
    _isRemoteNormal = YES;
    _localVideoSize = CGSizeZero;
    _isHidingControls = NO;
    _isFrontCamera = YES;
}

/**
 * 初始化视图
 * 开启屏幕常亮，背景透明色，添加手势
 * 添加对方头像背景视图，远程视频视图，本地视频视图，毛玻璃视图，透明容器视图，上下的黑色渐变视图
 */
- (void)initView {
    [UIApplication sharedApplication].idleTimerDisabled = YES;
    self.backgroundColor = AppColor.surface;
    [self addGestureRecognizer:self.tapGesture];
    [self addGestureRecognizer:self.panGesture];
    [self.bgImageView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self);
    }];
    if (self.conversation != nil) {
        [self.bgImageView web_setImageWithURL:[NSURL URLWithString:self.conversation.avatarURL]];
    }
    [self.remoteVideoView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self);
    }];
    [self.localVideoView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self);
    }];
    [self.veView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self);
    }];
    [self.containerView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self);
    }];
    [self.topLayerView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.top.right.equalTo(self);
        make.height.equalTo(@(CH_StatusBarHeight + 44));
    }];
    [self.bottomLayerView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.bottom.right.equalTo(self);
        make.height.equalTo(@HEIGHT_HomeBar);
    }];
    // 是拨打方
    if (_isSource) {
        /**
         * 拨打视频通话
         * 隐藏毛玻璃视图
         * 添加对方信息视图，取消按钮，切到语音通话按钮
         */
        if (_chatType == WebRTCChatTypeVideo) {
            [self.veView setHidden:YES];
            [self.userInviteView mas_makeConstraints:^(MASConstraintMaker *make) {
                make.top.equalTo(self.shrinkBtn.mas_bottom).offset(35);
                make.left.equalTo(self).offset(24);
                make.right.equalTo(self).offset(-24);
                make.height.equalTo(@70);
            }];
            [self.cancelBtn mas_makeConstraints:^(MASConstraintMaker *make) {
                make.left.equalTo(self).offset(84);
                make.height.equalTo(@92);
                make.width.equalTo(@64);
                make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-30);
            }];
            [self.switchAudioBtn mas_makeConstraints:^(MASConstraintMaker *make) {
                make.right.equalTo(self).offset(-84);
                make.height.equalTo(@92);
                make.width.equalTo(@80);
                make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-30);
            }];
        }else {
            /**
             * 拨打语音通话
             * 隐藏本地视频视图，远程视频视图
             * 添加对方信息视图，静音按钮，取消按钮，扬声器按钮
             * 设置毛玻璃颜色
             */
            [self.localVideoView setHidden:YES];
            [self.remoteVideoView setHidden:YES];
            [self.userInviteView mas_makeConstraints:^(MASConstraintMaker *make) {
                make.top.equalTo(self.shrinkBtn.mas_bottom).offset(123);
                make.left.equalTo(self).offset(24);
                make.right.equalTo(self).offset(-24);
                make.height.greaterThanOrEqualTo(@195);
            }];
            [self.muteBtn mas_makeConstraints:^(MASConstraintMaker *make) {
                make.left.equalTo(self).offset(46);
                make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
                make.width.equalTo(@64);
                make.height.equalTo(@92);
            }];
            [self.cancelBtn mas_makeConstraints:^(MASConstraintMaker *make) {
                make.centerX.equalTo(self);
                make.height.equalTo(@92);
                make.width.equalTo(@64);
                make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
            }];
            [self.speakerBtn mas_makeConstraints:^(MASConstraintMaker *make) {
                make.right.equalTo(self).offset(-46);
                make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
                make.width.equalTo(@64);
                make.height.equalTo(@92);
            }];
            _veView.backgroundColor = CH_HexColor(@"#070c10", 0.9);
            NSInteger index = _veView.subviews.count - 1;
            [_veView.subviews[index] setHidden:YES];
        }
    } else {// 是接听方
        /**
         * 接听视频通话
         * 添加和拨打方不同样式的用户信息视图
         * 添加接听按钮，拒绝按钮，切到音频接听按钮
         * 设置毛玻璃颜色
         */
        if (_chatType == WebRTCChatTypeVideo) {
            [self.userInviteView mas_makeConstraints:^(MASConstraintMaker *make) {
                make.top.equalTo(self.shrinkBtn.mas_bottom).offset(123);
                make.left.equalTo(self).offset(24);
                make.right.equalTo(self).offset(-24);
                make.height.greaterThanOrEqualTo(@195);
            }];
            [self.pickUpBtn mas_makeConstraints:^(MASConstraintMaker *make) {
                make.right.equalTo(self).offset(-84);
                make.height.equalTo(@92);
                make.width.equalTo(@64);
                make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-30);
            }];
            [self.declineBtn mas_makeConstraints:^(MASConstraintMaker *make) {
                make.left.equalTo(self).offset(84);
                make.height.equalTo(@92);
                make.width.equalTo(@64);
                make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-30);
            }];
            [self.switchAudioBtn mas_makeConstraints:^(MASConstraintMaker *make) {
                make.centerX.equalTo(self.pickUpBtn);
                make.bottom.equalTo(self.pickUpBtn.mas_top).offset(-28);
                make.height.equalTo(@92);
                make.width.equalTo(@80);
            }];

            _veView.backgroundColor = CH_HexColor(@"#070c10", 0.2);
            NSInteger index = _veView.subviews.count - 1;
            [_veView.subviews[index] setHidden:YES];
        }else {
            /**
             * 接听语音通话
             * 隐藏本地视频视图，隐藏远程视频视图
             * 撑开对方头像背景视图
             * 添加和拨打方不同样式的用户信息视图
             * 添加接听按钮，拒绝按钮
             * 设置毛玻璃背景颜色
             */
            [self.localVideoView setHidden:YES];
            [self.remoteVideoView setHidden:YES];
            [self.bgImageView mas_makeConstraints:^(MASConstraintMaker *make) {
                make.edges.equalTo(self);
            }];
            [self.veView mas_makeConstraints:^(MASConstraintMaker *make) {
                make.edges.equalTo(self);
            }];
            [self.userInviteView mas_makeConstraints:^(MASConstraintMaker *make) {
                make.top.equalTo(self.shrinkBtn.mas_bottom).offset(123);
                make.left.equalTo(self).offset(24);
                make.right.equalTo(self).offset(-24);
                make.height.greaterThanOrEqualTo(@195);
            }];
            [self.pickUpBtn mas_makeConstraints:^(MASConstraintMaker *make) {
                make.right.equalTo(self).offset(-84);
                make.height.equalTo(@92);
                make.width.equalTo(@64);
                make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-30);
            }];
            [self.declineBtn mas_makeConstraints:^(MASConstraintMaker *make) {
                make.left.equalTo(self).offset(84);
                make.height.equalTo(@92);
                make.width.equalTo(@64);
                make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-30);
            }];
            _veView.backgroundColor = CH_HexColor(@"#070c10", 0.9);
            NSInteger index = _veView.subviews.count - 1;
            [_veView.subviews[index] setHidden:YES];
        }
    }
    /**
     * 统一的为用户信息视图设置会话数据，拨打方开始...循环
     * 添加小窗按钮，聊天时长label，提示label，toastlabel
     */
    [self.userInviteView setConversation:_conversation];
    if (_isSource) {
        [self.userInviteView startShowWaiting];
    }
    [self.shrinkBtn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self).offset(11 + CH_StatusBarHeight);
        make.left.equalTo(self).offset(24);
        make.width.height.mas_equalTo(22);
    }];
    [self.chatTimeLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-170);
        make.centerX.equalTo(self);
        make.width.greaterThanOrEqualTo(@60);
        make.height.equalTo(@20);
    }];
    [self.alertLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(self);
        make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-260);
        make.width.greaterThanOrEqualTo(@(screenW - 48));
        make.height.lessThanOrEqualTo(@200);
    }];
    [self.keyAlertBtn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(self);
        make.bottom.equalTo(self.alertLabel.mas_top).offset(-20);
        make.width.greaterThanOrEqualTo(@20);
        make.height.equalTo(@28);
    }];
}

#pragma mark - Life Circle

- (void)layoutSubviews {
    [super layoutSubviews];
}

#pragma mark - Method


/// 开始音视频通话的方法
/// @param sourceID 通话拨打方的IMUID
/// @param targetID 通话接听方的IMUID
/// @param chatType 音视频通话类型，0:视频，1：音频
+ (void)startVideoChatWithSourceID:(NSString *)sourceID TargetID:(NSString *)targetID chatType:(WebRTCChatType)chatType {
    UIWindow *window = WindowSceneCoordinator.keyWindow;
    // 正在通话收到邀请，会给对方发送忙线消息
    if ([[CHGBVideoChatTool sharedInstance] hasVideoChatNow]) {
        NSLog(@"正在通话中");
        [[CHGBVideoChatTool sharedInstance] sendRTBusyWithSourceID:sourceID TargetID:targetID ChatType:chatType];
        return;
    }
    CHGBVideoChatView *view = [[CHGBVideoChatView alloc] initWithSourceUID:sourceID TargetUID:targetID ChatType:chatType];
    [CHGBVideoChatTool sharedInstance].delegate = view;
    [CHGBVideoChatTool initWebRTCWithSourceID:sourceID TargetID:targetID chatType:chatType];
    [[CHGBVideoChatTool sharedInstance] setRemoteVideoView:view.remoteVideoView.contentView];
    [[CHGBVideoChatTool sharedInstance] startPreviewWithVideoView:view.localVideoView.contentView];
    if (view.isSource) {
        // 拨打方准备发送通话邀请
        [[CHGBVideoChatTool sharedInstance] prepareSendVideoChatInvite];
    } else {
        // 接听方检查需不需要展示使用移动网络通话的对话框
        [[CHGBVideoChatTool sharedInstance] checkNeedShowWWANConfirm];
    }
    // 音视频通话工具会将拿到的本地视频尺寸传递给视图，视图调整本地视频视图的视频尺寸
    if (!CGSizeEqualToSize(CGSizeZero, view.localVideoSize)) {
        [view.localVideoView videoSizeChanged:view.localVideoSize];
    }
    if (window != nil) {
        [window endEditing:YES];
        [window addSubview:view];
        [view show];
    }
}

- (void)show {
    NSDictionary *userInfo = @{@"rorate": @(NO)};
    [[NSNotificationCenter defaultCenter] postNotificationName:@"VideoNotification" object:nil userInfo:userInfo];
    CGSize size = CGSizeMake(MIN(kScreenWidth, kScreenHeight), MAX(kScreenWidth, kScreenHeight));
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
            weakSelf.frame = CGRectMake(0, 0, size.width, size.height);
        } completion:^(BOOL finished) {
            
        }];
    });
}

- (void)hide {
    // 小窗状态下，不再提示通话结束之类的提示信息,隐藏提示label
    if (_isSmall) {
        [_keyAlertBtn setHidden:YES];
        [_alertLabel setHidden:YES];
    }
    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        weakSelf.frame = CGRectMake(0, kScreenHeight, kScreenWidth, kScreenHeight);
    } completion:^(BOOL finished) {
        /**
         * 先停止隐藏UIControls的计时器
         * 再销毁工具类本次通话的数据，停止播放音效，移除本身，取消屏幕常亮
         */
        [[CHGCDTimerManager sharedInstance] cancelTimerWithName:weakSelf.hideControlsTimerName];
        [[CHGBVideoChatTool sharedInstance] destroyCurrent];
        [CHGBVideoChatAlertTool stopPlay];
        [weakSelf removeFromSuperview];
        [UIApplication.sharedApplication setIdleTimerDisabled:NO];
        
        NSDictionary *userInfo = @{@"rorate": @(YES)};
        [[NSNotificationCenter defaultCenter] postNotificationName:@"VideoNotification" object:nil userInfo:userInfo];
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

/**
 * 缩小到小窗视图的方法
 * 隐藏所有UIControls，隐藏提示label，toastLabel
 */
- (void)shrinkToSmallWindow {
    [self.containerView setHidden:YES];
    [self.alertLabel setHidden:YES];
    [self.keyAlertBtn setHidden:YES];
    if (_chatType == WebRTCChatTypeVideo) { // 视频
        if (_status < WebRTCVideoChatStatusConnected) { // 未接通
            /**
             * 重设本地视频视图的约束和圆角
             * 重设远程视频视图的约束和圆角，隐藏远程视频视图
             * 如果是接听方，在视频通话未接听时，会有毛玻璃效果，重设毛玻璃视图的约束和圆角
             * 添加显示等待接听的label
             */
            [self.localVideoView mas_remakeConstraints:^(MASConstraintMaker *make) {
                make.top.left.equalTo(self).offset(8);
                make.bottom.right.equalTo(self).offset(-8);
            }];
            [self.remoteVideoView mas_remakeConstraints:^(MASConstraintMaker *make) {
                make.top.left.equalTo(self).offset(8);
                make.bottom.right.equalTo(self).offset(-8);
            }];
            self.remoteVideoView.layer.cornerRadius = 8;
            self.remoteVideoView.clipsToBounds = YES;
            //[self.remoteVideoView setHidden:YES];
            self.localVideoView.layer.cornerRadius = 8;
            self.localVideoView.clipsToBounds = YES;
            if (_isTarget) {
                [self.veView mas_remakeConstraints:^(MASConstraintMaker *make) {
                    make.top.left.equalTo(self).offset(8);
                    make.bottom.right.equalTo(self).offset(-8);
                }];
                self.veView.layer.cornerRadius = 8;
                self.veView.clipsToBounds = YES;
            }
            [self.swTipLabel mas_remakeConstraints:^(MASConstraintMaker *make) {
                make.width.greaterThanOrEqualTo(@48);
                make.height.equalTo(@12);
                make.centerX.equalTo(self);
                make.bottom.equalTo(self).offset(-16);
            }];
            [self.swTipLabel setHidden:NO];
        } else {
            /**
             * 视频通话已接通
             * 重设远程视频视图的圆角和约束
             * 隐藏本地视频视图
             */
            [self.remoteVideoView mas_remakeConstraints:^(MASConstraintMaker *make) {
                make.top.left.equalTo(self).offset(8);
                make.bottom.right.equalTo(self).offset(-8);
            }];
            [self.localVideoView setHidden:YES];
            self.remoteVideoView.layer.cornerRadius = 8;
            self.remoteVideoView.clipsToBounds = YES;
        }
        // 隐藏对方头像背景视图
        [self.bgImageView setHidden:YES];
    } else { // 音频缩小窗，隐藏毛玻璃视图，隐藏对方头像背景视图
        [self.veView setHidden:YES];
        [self.bgImageView setHidden:YES];
    }
    // 音频通话和视频通话的frame不一致，样式也不一致
    [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        if (self.chatType == WebRTCChatTypeAudio) {
            self.frame = CGRectMake(screenW - 80, CH_StatusBarHeight + 204, 80, 80);
        } else {
            self.frame = CGRectMake(screenW - 87, CH_StatusBarHeight + 204, 87, 124.5);
        }
    } completion:^(BOOL finished) {
        /**
         * 添加边框视图，触发其drawRect方法绘制边框和背景
         * 如果是音频，添加音频小窗视图，音频小窗默认显示电话图标和等待接听，如果已经接听显示通话时间
         */
        self.borderView.frame = self.bounds;
        [self insertSubview:self.borderView atIndex:0];
        [self.borderView setNeedsLayout];
        if (self.chatType == WebRTCChatTypeAudio) {
            self.voiceWindowView.frame = CGRectMake(8, 8, self.width - 16, self.height - 16);
            if (self.status == WebRTCVideoChatStatusConnected) {
                [self.voiceWindowView setTime:[self.chatTimeLabel getChatTimeSeconds]];
                [self.voiceWindowView startTimerCount];
            }
            [self addSubview:self.voiceWindowView];
        }
    }];
}

/**
 * 从小窗状态扩展到全屏状态
 * 将视图前置，避免被弹窗遮挡，隐藏边框视图，移除音频小窗视图，隐藏小窗的提示label
 */
- (void)expandToNormalWindow {
    UIWindow *window = WindowSceneCoordinator.keyWindow;
    [window bringSubviewToFront:self];
    [window endEditing:YES];
    [self.containerView setHidden:NO];
    [self.borderView setHidden:YES];
    [self.borderView removeFromSuperview];
    _borderView = nil;
    [_voiceWindowView removeFromSuperview];
    _voiceWindowView = nil;
    [self.swTipLabel setHidden:YES];
    //self.layer.mask = nil;
    
    if (_chatType == WebRTCChatTypeVideo) { // 视频
        if (_status < WebRTCVideoChatStatusConnected) { // 未接通
            /**
             * 重设本地视频和远程视频视图的约束和圆角，显示远程视频视图
             * 如果是接听方，重设毛玻璃视图，重设圆角
             */
            [self.localVideoView mas_remakeConstraints:^(MASConstraintMaker *make) {
                make.edges.equalTo(self);
            }];
            [self.remoteVideoView mas_remakeConstraints:^(MASConstraintMaker *make) {
                make.edges.equalTo(self);
            }];
            self.remoteVideoView.layer.cornerRadius = 0;
            self.remoteVideoView.clipsToBounds = NO;
            //[self.remoteVideoView setHidden:NO];
            self.localVideoView.layer.cornerRadius = 0;
            self.localVideoView.clipsToBounds = NO;
            if (_isTarget) {
                [self.veView mas_remakeConstraints:^(MASConstraintMaker *make) {
                    make.edges.equalTo(self);
                }];
                self.veView.layer.cornerRadius = 0;
                self.veView.clipsToBounds = NO;
            }
        } else { // 已接通
            if (_isRemoteNormal) {
                /**
                 * 如果是远大近小的正常情况
                 * 重设远程视频视图的约束，圆角
                 * 让UIControl的容器视图显示在最前，后面是本地视频视图，最后是远程视频视图，确保UI不会被遮盖
                 */
                [self.remoteVideoView mas_remakeConstraints:^(MASConstraintMaker *make) {
                    make.edges.equalTo(self);
                }];
                [self.localVideoView setHidden:NO];
                self.remoteVideoView.layer.cornerRadius = 0;
                self.remoteVideoView.clipsToBounds = NO;
                [self bringSubviewToFront:self.remoteVideoView];
                [self bringSubviewToFront:self.localVideoView];
                [self bringSubviewToFront:self.containerView];
            } else {
                /**
                 * 如果是近大远小的情况
                 * 设置远程视频视图圆角，约束，扩展本地视频视图到全屏，近大远小的情况下，小窗只会显示远程视频，所以本地视频是被隐藏的
                 * 需要显示本地视频，确保最前时UIControl容器视图，后面是小的远程视频视图，最后是大的本地视频视图
                 */
                self.remoteVideoView.layer.cornerRadius = 10;
                self.remoteVideoView.clipsToBounds = YES;
                [self.localVideoView mas_remakeConstraints:^(MASConstraintMaker *make) {
                    make.edges.equalTo(self);
                }];
                [self.remoteVideoView mas_remakeConstraints:^(MASConstraintMaker *make) {
                    make.top.equalTo(self.topLayerView.mas_bottom);
                    make.right.equalTo(self).offset(-5);
                    make.width.equalTo(@90);
                    make.height.equalTo(@160);
                }];
                [self.localVideoView setHidden:NO];
                [self bringSubviewToFront:self.localVideoView];
                [self bringSubviewToFront:self.remoteVideoView];
                [self bringSubviewToFront:self.containerView];
            }
        }
        [self.bgImageView setHidden:NO];
    } else { // 音频
        /**
         * 显示毛玻璃视图
         * 显示对方用户信息视图
         * 显示对方头像背景视图
         */
        [self.veView setHidden:NO];
        [self.veView mas_remakeConstraints:^(MASConstraintMaker *make) {
            make.edges.equalTo(self);
        }];
        //[self.userInviteView setHidden:NO];
        [self.bgImageView setHidden:NO];
    }
    /**
     * 显示UIControl
     * 让提示label和toastLabel前置，重设自身的约束到全屏
     */
    [self showControls];
    [self bringSubviewToFront:self.alertLabel];
    [self bringSubviewToFront:self.keyAlertBtn];
    [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        self.frame = CGRectMake(0, 0, screenW, screenH);
    } completion:^(BOOL finished) {
        
    }];
}

- (void)disableBtns {
    [self setUserInteractionEnabled:NO];
}

- (void)hideControls {
    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:0.2 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        weakSelf.containerView.alpha = 0;
        weakSelf.topLayerView.alpha = 0;
        weakSelf.bottomLayerView.alpha = 0;
        weakSelf.chatTimeLabel.alpha = 0;
    } completion:^(BOOL finished) {
        weakSelf.isHidingControls = YES;
    }];
}

- (void)showControls {
    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:0.1 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        weakSelf.containerView.alpha = 1;
        weakSelf.topLayerView.alpha = 1;
        weakSelf.bottomLayerView.alpha = 1;
        weakSelf.chatTimeLabel.alpha = 1;
    } completion:^(BOOL finished) {
        weakSelf.isHidingControls = NO;
    }];
}

#pragma mark - Timer

- (void)startHideControlsTimer {
    __weak typeof(self) weakSelf = self;
    [[CHGCDTimerManager sharedInstance] scheduledGCDTimerWithName:self.hideControlsTimerName interval:10.0 queue:dispatch_get_global_queue(0, 0) repeats:YES action:^{
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!weakSelf.isHidingControls) {
                [weakSelf hideControls];
            }
        });
    }];
}

- (void)stopHideControlsTimer {
    [[CHGCDTimerManager sharedInstance] cancelTimerWithName:self.hideControlsTimerName];
}

#pragma mark - Action

- (void)shrinkBtnTapped:(UIButton *)sender {
    if (!_isSmall) {
        [self shrinkToSmallWindow];
        _isSmall = YES;
    }
}

- (void)cancelBtnTapped:(UIButton *)sender {
    [[CHGBVideoChatTool sharedInstance] sendCancel];
}

- (void)switchAudioBtnTapped:(UIButton *)sender {
    //[self alertWithMessage:@"切换到语音"];
    _isSpeaker = NO;
    _chatType = WebRTCChatTypeAudio;
    [CHGBVideoChatAlertTool stopPlay];
    [[CHGBVideoChatTool sharedInstance] switchVideoChatToAudioChat];
    [self toastAlertWithMessage:@"已切到语音通话，请使用听筒接听"];
}

- (void)pickUpBtnTapped:(UIButton *)sender {
    [CHGBVideoChatAlertTool stopPlay];
    [[CHGBVideoChatTool sharedInstance] sendTargetJoind];
}

- (void)declineBtnTapped:(UIButton *)sender {
    [CHGBVideoChatAlertTool stopPlay];
    [[CHGBVideoChatTool sharedInstance] sendDecline];
}

- (void)hangupBtnTapped:(UIButton *)sender {
    [[CHGBVideoChatTool sharedInstance] sendChatEnd];
}

- (void)switchCameraBtnTapped:(UIButton *)sender {
    [[CHGBVideoChatTool sharedInstance] switchCamera];
    if (_isFrontCamera) {
        _isFrontCamera = NO;
        self.localVideoView.contentView.transform = CGAffineTransformMakeScale(1.0, 1.0);
    } else {
        _isFrontCamera = YES;
        self.localVideoView.contentView.transform = CGAffineTransformMakeScale(-1.0, 1.0);
    }
}

- (void)muteBtnTapped:(UIButton *)sender {
    if (_isMute) {
        [[CHGBVideoChatTool sharedInstance] unmute];
        [self toastAlertWithMessage:@"已经取消静音"];
    } else {
        [[CHGBVideoChatTool sharedInstance] mute];
        [self toastAlertWithMessage:@"已经设置成静音"];
    }
}

- (void)speakerBtnTapped:(UIButton *)sender {
    if (_isSpeaker) {
        [[CHGBVideoChatTool sharedInstance] switchSpeakerOff];
        [self toastAlertWithMessage:@"已经切换成听筒播放声音"];
    } else {
        [[CHGBVideoChatTool sharedInstance] switchSpeakerOn];
        [self toastAlertWithMessage:@"已经切换成扬声器播放声音"];
    }
}

/// 单击手势中计算触摸点是否是屏幕右上角小屏显示的区域
/// @param point 触摸点
- (BOOL)calculateTouchIsInRightTopWithPoint:(CGPoint)point{
    CGRect rightTopRect;
    if (_isRemoteNormal) {
        rightTopRect = self.localVideoView.frame;
    } else {
        rightTopRect = self.remoteVideoView.frame;
    }
    
    CGFloat maxX = rightTopRect.origin.x + rightTopRect.size.width;
    CGFloat maxY = rightTopRect.origin.y + rightTopRect.size.height;
    return point.x >= rightTopRect.origin.x && point.x <= maxX && point.y >= rightTopRect.origin.y && point.y <= maxY;
}

/**
 * 单击手势的识别Action
 * 如果是小窗，则扩展到全屏
 * 如果不是执行正常操作，音频通话和未连接不响应单击手势
 * 判断是否在屏幕右上方小窗，是的话，执行正常操作，切换远近的视频视图大小和位置
 */
- (void)tapGestureRecognized:(UITapGestureRecognizer *)sender {
    if (_isSmall) {
        [self expandToNormalWindow];
        _isSmall = NO;
    } else {
        CGPoint point = [sender locationInView:self];
        BOOL isInRightTop = [self calculateTouchIsInRightTopWithPoint:point];
        
        if (_chatType == WebRTCChatTypeAudio) {
            return;
        }
        
        if (_status < WebRTCVideoChatStatusConnected) {
            return;
        }
        // 小屏区域
        if (isInRightTop) {
            // 远大近小
            if (_isRemoteNormal) {
                /**
                 * 清除本地视频视图圆角和约束，扩展到全屏
                 * 重设远程视频视图圆角和约束，缩小到小屏
                 * 切换远近的前后位置，近在后，远在线，最前是控制层
                 */
                self.localVideoView.layer.cornerRadius = 0;
                self.localVideoView.clipsToBounds = NO;
                [self.localVideoView mas_remakeConstraints:^(MASConstraintMaker *make) {
                    make.edges.equalTo(self);
                }];
                [self.remoteVideoView mas_remakeConstraints:^(MASConstraintMaker *make) {
                    make.top.equalTo(self.topLayerView.mas_bottom);
                    make.right.equalTo(self).offset(-5);
                    make.width.equalTo(@90);
                    make.height.equalTo(@160);
                }];
                self.remoteVideoView.layer.cornerRadius = 10;
                self.remoteVideoView.clipsToBounds = YES;
                [self bringSubviewToFront:self.remoteVideoView];
                [self bringSubviewToFront:self.containerView];
            } else { // 近大远小
                /**
                 * 清除远程视频视图的圆角和约束，扩展到全屏
                 * 重设本地视频视图的圆角和约束，缩小到小屏
                 * 切换远近的位置，近在前，远在后，最前是控制层
                 */
                self.remoteVideoView.layer.cornerRadius = 0;
                self.remoteVideoView.clipsToBounds = NO;
                [self.remoteVideoView mas_remakeConstraints:^(MASConstraintMaker *make) {
                    make.edges.equalTo(self);
                }];
                self.localVideoView.layer.cornerRadius = 10;
                self.localVideoView.clipsToBounds = YES;
                [self.localVideoView mas_remakeConstraints:^(MASConstraintMaker *make) {
                    make.top.equalTo(self.topLayerView.mas_bottom);
                    make.right.equalTo(self).offset(-5);
                    make.width.equalTo(@90);
                    make.height.equalTo(@160);
                }];
                [self bringSubviewToFront:self.localVideoView];
                [self bringSubviewToFront:self.containerView];
            }
            // 切换标志位
            _isRemoteNormal = !_isRemoteNormal;
        } else {
            /**
             * 点击在其他区域
             * 控制层隐藏的话，显示控制层，启动隐藏控制层计时器
             * 控制层显示的话，隐藏控制层
             */
            if (_isHidingControls || [self.containerView isHidden] || self.containerView.alpha == 0) {
                [self showControls];
                [self startHideControlsTimer];
            } else {
                [self hideControls];
            }
        }
    }
}

/// 小窗状态下的拖动手势识别的Action
/// @param sender 拖动手势识别器
- (void)panGestureRecognized:(UIPanGestureRecognizer *)sender {
    if (!_isSmall) {
        return;
    }
    
    if (sender.state == UIGestureRecognizerStateChanged || sender.state == UIGestureRecognizerStateEnded) {
        CGFloat width = self.width;
        CGFloat height = self.height;
        
        CGPoint offset = [sender translationInView:self];
        NSLog(@"offset is %@", NSStringFromCGPoint(offset));
        //x = offset.x + x;
        //y = offset.y + y;
        self.centerX = offset.x + self.centerX;
        self.centerY = offset.y + self.centerY;
        
        // 在拖动中显示四边圆角，限制x和y的范围
        if (sender.state == UIGestureRecognizerStateChanged) {
            if (self.maxX >= kScreenWidth) {
                self.x = kScreenWidth - width;
            } else if (self.x <= 0) {
                self.x = 0;
            }
            if (self.y <= 0) {
                self.y = 0;
            } else if (self.maxY >= kScreenHeight) {
                self.y = kScreenHeight - height;
            }
            [self.borderView setPosition:0];
        } else { // 拖动结束后如果小窗在屏幕右侧，则动画移动小窗到右侧贴边
            if (self.maxX >= kScreenWidth || self.centerX >= kScreenWidth / 2) {
                [UIView animateWithDuration:0.2 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
                    self.x = kScreenWidth - width;
                } completion:^(BOOL finished) {
                    [self.borderView setPosition:1];
                }];
            } else if (self.x <= 0 || self.centerX < kScreenWidth / 2) {
                // 拖动结束后如果小窗在屏幕左侧，则动画移动小窗到左侧贴边
                [UIView animateWithDuration:0.2 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
                    self.x = 0;
                } completion:^(BOOL finished) {
                    [self.borderView setPosition:-1];
                }];
            }
            // 限制小窗的上下边不超出屏幕
            if (self.y <= 0) {
                [UIView animateWithDuration:0.2 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
                    self.y = 0;
                } completion:^(BOOL finished) {
                    
                }];
            } else if (self.maxY >= kScreenHeight) {
                [UIView animateWithDuration:0.2 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
                    self.y = kScreenHeight - height;
                } completion:^(BOOL finished) {
                    
                }];
            }
        }
        // 重置位移距离，否则会越来越大
        [sender setTranslation:CGPointZero inView:self];
    }
}

#pragma mark - CHGBVideoChatToolDelegate

- (void)WebRTCStatusChanged:(WebRTCVideoChatStatus)status {
    _status = status;
}

- (void)localVideoResolutionChanged:(CGSize)res {
    _localVideoSize = res;
}


/// 更新UI到连接状态的方法
- (void)updateUIToConnectedStatus {
    dispatch_async(dispatch_get_main_queue(), ^{
        /**
         * 统一添加挂断按钮
         * 通话时间开始计时
         * 隐藏小窗的提示label
         * 拨打方结束...循环
         */
        [self.hangupBtn mas_makeConstraints:^(MASConstraintMaker *make) {
            make.centerX.equalTo(self);
            make.width.equalTo(@64);
            make.height.equalTo(@92);
            make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
        }];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (ino64_t)(1 * NSEC_PER_SEC)), dispatch_get_global_queue(0, 0), ^{
            dispatch_async(dispatch_get_main_queue(), ^{
                [self.chatTimeLabel startCount];
            });
        });
        [self.chatTimeLabel setHidden:NO];
        [self.swTipLabel setHidden:YES];
        [self.userInviteView stopShowWaiting];
        // 是拨打方
        if (self.isSource) {
            // 拨打视频通话
            if (self.chatType == WebRTCChatTypeVideo) {
                /**
                 * 隐藏对方用户信息视图
                 * 隐藏取消通话按钮，缩小本地视频视图到右上角，增加圆角
                 * 切到语音通话按钮重设约束，添加切换摄像头按钮
                 * 打开隐藏UIControls的计时器
                 */
                [self.userInviteView setHidden:YES];
                [self.cancelBtn setHidden:YES];
                [self.localVideoView mas_remakeConstraints:^(MASConstraintMaker *make) {
                    make.top.equalTo(self.topLayerView.mas_bottom);
                    make.right.equalTo(self).offset(-5);
                    make.width.equalTo(@90);
                    make.height.equalTo(@160);
                }];
                self.localVideoView.layer.cornerRadius = 10;
                self.localVideoView.clipsToBounds = YES;
                if (self.isSmall) {
                    [self.localVideoView setHidden:YES];
                    [self.remoteVideoView setHidden:NO];
                }
                [self.switchAudioBtn mas_remakeConstraints:^(MASConstraintMaker *make) {
                    make.left.equalTo(self).offset(46);
                    make.width.equalTo(@80);
                    make.height.equalTo(@92);
                    make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
                }];
                [self.switchCameraBtn mas_makeConstraints:^(MASConstraintMaker *make) {
                    make.right.equalTo(self).offset(-46);
                    make.width.equalTo(@72);
                    make.height.equalTo(@92);
                    make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
                }];
                [self startHideControlsTimer];
                //[self hideControls];
            } else {
                /**
                 * 拨打语音通话
                 * 对方用户信息视图，隐藏描述
                 * 隐藏取消按钮
                 * 如果是小窗状态，获取当前通话计时，开始音频小窗视图的计时
                 * 静音按钮，扬声器按钮重设约束
                 */
                [self.userInviteView hideChatDesc];
                [self.cancelBtn setHidden:YES];
                if (self.isSmall) {
                    [self.voiceWindowView setTime:[self.chatTimeLabel getChatTimeSeconds]];
                    [self.voiceWindowView startTimerCount];
                }
                [self.muteBtn mas_remakeConstraints:^(MASConstraintMaker *make) {
                    make.left.equalTo(self).offset(46);
                    make.width.equalTo(@64);
                    make.height.equalTo(@92);
                    make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
                }];
                [self.speakerBtn mas_remakeConstraints:^(MASConstraintMaker *make) {
                    make.right.equalTo(self).offset(-46);
                    make.width.equalTo(@64);
                    make.height.equalTo(@92);
                    make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
                }];
            }
        } else {
            /**
             * 接听视频通话
             * 隐藏毛玻璃视图，对方用户信息视图，拒绝按钮，接听按钮
             * 重设本地视图视图约束，圆角，放在屏幕右上角
             * 如果是小窗状态下，隐藏本地视频视图
             * 切到语音通话按钮重设约束，添加切换摄像头按钮
             * 开启隐藏UIControls的计时器
             */
            if (self.chatType == WebRTCChatTypeVideo) {
                [self.veView setHidden:YES];
                [self.userInviteView setHidden:YES];
                [self.declineBtn setHidden:YES];
                [self.pickUpBtn setHidden:YES];
                self.localVideoView.layer.cornerRadius = 10;
                self.localVideoView.clipsToBounds = YES;
                [self.localVideoView mas_remakeConstraints:^(MASConstraintMaker *make) {
                    make.top.equalTo(self.topLayerView.mas_bottom);
                    make.right.equalTo(self).offset(-5);
                    make.width.equalTo(@90);
                    make.height.equalTo(@160);
                }];
                if (self.isSmall) {
                    [self.localVideoView setHidden:YES];
                    //[self.remoteVideoView setHidden:NO];
                }
                [self.switchAudioBtn mas_remakeConstraints:^(MASConstraintMaker *make) {
                    make.left.equalTo(self).offset(46);
                    make.width.equalTo(@80);
                    make.height.equalTo(@92);
                    make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
                }];
                [self.switchCameraBtn mas_makeConstraints:^(MASConstraintMaker *make) {
                    make.right.equalTo(self).offset(-46);
                    make.width.equalTo(@72);
                    make.height.equalTo(@92);
                    make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
                }];
                //[self hideControls];
                [self startHideControlsTimer];
            } else {
                /**
                 * 接听语音通话
                 * 隐藏拒绝按钮，接听按钮，隐藏对方用户信息视图的描述
                 * 如果是小窗状态，获取当前通话的计时，开始音频小窗的通话计时
                 * 添加静音按钮，添加扬声器按钮
                 */
                [self.declineBtn setHidden:YES];
                [self.pickUpBtn setHidden:YES];
                [self.userInviteView hideChatDesc];
                if (self.isSmall) {
                    [self.voiceWindowView setTime:[self.chatTimeLabel getChatTimeSeconds]];
                    [self.voiceWindowView startTimerCount];
                }
                [self.muteBtn mas_remakeConstraints:^(MASConstraintMaker *make) {
                    make.left.equalTo(self).offset(46);
                    make.width.equalTo(@64);
                    make.height.equalTo(@92);
                    make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
                }];
                [self.speakerBtn mas_makeConstraints:^(MASConstraintMaker *make) {
                    make.right.equalTo(self).offset(-46);
                    make.width.equalTo(@64);
                    make.height.equalTo(@92);
                    make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
                }];
            }
        }
    });
}

/// 切换视频通话到语音通话UI的方法
- (void)switchVideoUIToAudioUI {
    __weak typeof(self) weakSelf = self;
    /**
     * 隐藏本地，远程视频视图，隐藏切换到语音通话按钮，显示毛玻璃视图，修改背景色，显示对方头像背景视图
     * 停止隐藏UIControls定时器的计时，显示UIControls
     */
    dispatch_async(dispatch_get_main_queue(), ^{
        [UIApplication sharedApplication].idleTimerDisabled = YES;
        [weakSelf.localVideoView setHidden:YES];
        [weakSelf.remoteVideoView setHidden:YES];
        [weakSelf.switchAudioBtn setHidden:YES];
        [weakSelf.veView setHidden:NO];
        weakSelf.veView.backgroundColor = CH_HexColor(@"#070c10", 0.9);
        NSInteger index = weakSelf.veView.subviews.count - 1;
        [weakSelf.veView.subviews[index] setHidden:YES];
        [weakSelf.bgImageView setHidden:NO];
        [weakSelf stopHideControlsTimer];
        [weakSelf showControls];
        if (weakSelf.isSmall) {
            /**
             * 如果是小窗状态
             * 隐藏毛玻璃视图，隐藏对方头像背景视图
             * 重设自己的frame，添加边框视图，音频小窗视图
             * 设置对方用户信息视图为音频通话样式，隐藏描述，不隐藏对方用户信息视图
             * 应对已经视频通话接通的情况下，没有静音和扬声器按钮，添加静音按钮和扬声器按钮，隐藏切换摄像头按钮
             */
            [weakSelf.veView setHidden:YES];
            [weakSelf.bgImageView setHidden:YES];
            weakSelf.frame = CGRectMake(screenW - 80, CH_StatusBarHeight + 204, 80, 80);
            weakSelf.borderView.frame = self.bounds;
            weakSelf.voiceWindowView.frame = CGRectMake(8, 8, self.width - 16, self.height - 16);
            [weakSelf.voiceWindowView setTime:[self.chatTimeLabel getChatTimeSeconds]];
            [weakSelf.voiceWindowView startTimerCount];
            [weakSelf addSubview:self.voiceWindowView];
            [weakSelf.userInviteView setHidden:NO];
            [weakSelf.userInviteView setChatType:self.chatType];
            [weakSelf.userInviteView hideChatDesc];
            [weakSelf.userInviteView mas_remakeConstraints:^(MASConstraintMaker *make) {
                make.top.equalTo(self.shrinkBtn.mas_bottom).offset(123);
                make.left.equalTo(self).offset(24);
                make.right.equalTo(self).offset(-24);
                make.height.greaterThanOrEqualTo(@195);
            }];
            [weakSelf.switchCameraBtn setHidden:YES];
            [weakSelf.muteBtn mas_remakeConstraints:^(MASConstraintMaker *make) {
                make.left.equalTo(self).offset(46);
                make.width.equalTo(@64);
                make.height.equalTo(@92);
                make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
            }];
            [weakSelf.speakerBtn mas_remakeConstraints:^(MASConstraintMaker *make) {
                make.right.equalTo(self).offset(-46);
                make.width.equalTo(@64);
                make.height.equalTo(@92);
                make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
            }];
        } else {
            // 发起方
            if (weakSelf.isSource) {
                /**
                 * 发起方未接听
                 * 添加静音按钮，移动取消按钮，添加扬声器按钮
                 */
                if (weakSelf.status < WebRTCVideoChatStatusConnected) {
                    [weakSelf.muteBtn mas_remakeConstraints:^(MASConstraintMaker *make) {
                        make.left.equalTo(self).offset(46);
                        make.width.equalTo(@64);
                        make.height.equalTo(@92);
                        make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
                    }];
                    [weakSelf.cancelBtn mas_makeConstraints:^(MASConstraintMaker *make) {
                        make.centerX.equalTo(self);
                        make.width.equalTo(@72);
                        make.height.equalTo(@92);
                        make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
                    }];
                    [weakSelf.speakerBtn mas_makeConstraints:^(MASConstraintMaker *make) {
                        make.right.equalTo(self).offset(-46);
                        make.width.equalTo(@64);
                        make.height.equalTo(@92);
                        make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
                    }];
                    
                } else {
                    /**
                     * 发起方已接听
                     * 隐藏取消按钮，隐藏切换摄像头按钮
                     * 添加静音按钮，添加扬声器按钮
                     * 对方用户信息视图隐藏描述
                     */
                    [weakSelf.cancelBtn setHidden:YES];
                    [weakSelf.switchCameraBtn setHidden:YES];
                    [weakSelf.muteBtn mas_remakeConstraints:^(MASConstraintMaker *make) {
                        make.left.equalTo(self).offset(46);
                        make.width.equalTo(@64);
                        make.height.equalTo(@92);
                        make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
                    }];
                    [weakSelf.speakerBtn mas_makeConstraints:^(MASConstraintMaker *make) {
                        make.right.equalTo(self).offset(-46);
                        make.width.equalTo(@64);
                        make.height.equalTo(@92);
                        make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
                    }];
                    [weakSelf.userInviteView hideChatDesc];
                }
            } else {
                // 接听方
                /**
                 * 未接听的情况下，只切换接听的图标
                 * 已经接听的情况下，添加静音按钮，隐藏切换摄像头按钮，添加扬声器按钮
                 * 隐藏对方用户信息视图的描述
                 */
                if (weakSelf.status < WebRTCVideoChatStatusConnected) {
                    [weakSelf.pickUpBtn setImage:[UIImage imageNamed:@"audio_chat_pickup"] forState:UIControlStateNormal];
                } else {
                    [weakSelf.muteBtn mas_remakeConstraints:^(MASConstraintMaker *make) {
                        make.left.equalTo(self).offset(46);
                        make.width.equalTo(@64);
                        make.height.equalTo(@92);
                        make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
                    }];
                    [weakSelf.switchCameraBtn setHidden:YES];
                    [weakSelf.speakerBtn mas_makeConstraints:^(MASConstraintMaker *make) {
                        make.right.equalTo(self).offset(-46);
                        make.width.equalTo(@64);
                        make.height.equalTo(@92);
                        make.bottom.equalTo(self.bottomLayerView.mas_top).offset(-58);
                    }];
                    [weakSelf.userInviteView hideChatDesc];
                }
            }
            /**
             * 显示对方用户信息视图，切换对方用户信息视图的样式
             */
            [weakSelf.userInviteView setHidden:NO];
            [weakSelf.userInviteView setChatType:self.chatType];
            [weakSelf.userInviteView mas_remakeConstraints:^(MASConstraintMaker *make) {
                make.top.equalTo(self.shrinkBtn.mas_bottom).offset(123);
                make.left.equalTo(self).offset(24);
                make.right.equalTo(self).offset(-24);
                make.height.greaterThanOrEqualTo(@195);
            }];
        }
    });
}

- (void)needCloseView {
    [self hide];
}

- (void)needCloseViewWithMessage:(NSString *)message{
    [self.keyAlertBtn setTitle:message forState:UIControlStateNormal];
    CGSize size = [message stringSizeWithFont:kFont(14) maxWidth:300];
    [self.keyAlertBtn mas_updateConstraints:^(MASConstraintMaker *make) {
        make.width.greaterThanOrEqualTo(@(size.width + 20));
    }];
    if (!_isSmall) {
        [_keyAlertBtn setHidden:NO];
    }
    [_chatTimeLabel stopCount];
    [self disableBtns];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (ino64_t)(1 * NSEC_PER_SEC)), dispatch_get_global_queue(0, 0), ^{
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf hide];
        });
    });
}

- (void)chatTypeSwitchedToAudio {
    _chatType = WebRTCChatTypeAudio;
    _isSpeaker = NO;
}

- (void)speakerSwitchedOn {
    _isSpeaker = YES;
    if (_speakerBtn) {
        [self.speakerBtn setSelected:YES];
    }
}

- (void)speakerSwitchedOff {
    _isSpeaker = NO;
    if (_speakerBtn) {
        [self.speakerBtn setSelected:NO];
    }
}

- (void)didMute {
    _isMute = YES;
    if (_muteBtn) {
        [self.muteBtn setSelected:YES];
    }
}

- (void)didUnmute {
    _isMute = NO;
    if (_muteBtn) {
        [self.muteBtn setSelected:NO];
    }
}

- (void)alertWithMessage:(NSString *)message {
    self.alertLabel.text = message;
    if (!_isSmall) {
        [_alertLabel setHidden:NO];
    }
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (ino64_t)(5 * NSEC_PER_SEC)), dispatch_get_global_queue(0, 0), ^{
        dispatch_async(dispatch_get_main_queue(), ^{
            [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
                weakSelf.alertLabel.alpha = 0;
            } completion:^(BOOL finished) {
                [weakSelf.alertLabel setHidden:YES];
                weakSelf.alertLabel.alpha = 1;
                weakSelf.alertLabel.text = @"";
            }];
        });
    });
}

- (void)toastAlertWithMessage:(NSString *)message {
    [self.keyAlertBtn setTitle:message forState:UIControlStateNormal];
    CGSize size = [message stringSizeWithFont:kFont(14) maxWidth:300];
    [self.keyAlertBtn mas_updateConstraints:^(MASConstraintMaker *make) {
        make.width.greaterThanOrEqualTo(@(size.width + 20));
    }];
    if (!_isSmall) {
        [_keyAlertBtn setHidden:NO];
    }
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (ino64_t)(3 * NSEC_PER_SEC)), dispatch_get_global_queue(0, 0), ^{
        dispatch_async(dispatch_get_main_queue(), ^{
            [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
                weakSelf.keyAlertBtn.alpha = 0;
            } completion:^(BOOL finished) {
                [weakSelf.keyAlertBtn setHidden:YES];
                weakSelf.keyAlertBtn.alpha = 1;
                [weakSelf.keyAlertBtn setTitle:@"" forState:UIControlStateNormal];
            }];
        });
    });
}

- (void)steadyToastAlertWithMessage:(NSString *)message {
    [self.keyAlertBtn setTitle:message forState:UIControlStateNormal];
    CGSize size = [message stringSizeWithFont:kFont(14) maxWidth:300];
    [self.keyAlertBtn mas_updateConstraints:^(MASConstraintMaker *make) {
        make.width.greaterThanOrEqualTo(@(size.width + 20));
    }];
    if (!_isSmall) {
        [_keyAlertBtn setHidden:NO];
    }
}

- (void)alertWWANChatConfirm {
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        [CHGBVideoChatAlertView showWithComfirmBlock:^{
            // 发送邀请
            if (weakSelf.isSource) {
                [[CHGBVideoChatTool sharedInstance] sendVideoChatInviteMessageWithChatType:weakSelf.chatType];
            }
        } CancelBlock:^{
            // 发起方关闭页面
            if (weakSelf.isSource) {
                [[CHGBVideoChatTool sharedInstance] reportVideoChatStatusWithStatus:0];
                [weakSelf hide];
            } else {
                // 接听方发送拒绝
                [[CHGBVideoChatTool sharedInstance] sendDecline];
            }
        }];
    });
//    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (ino64_t)(1 * NSEC_PER_SEC)), dispatch_get_global_queue(0, 0), ^{
//
//    });
}

#pragma mark - RTCVideoViewDelegate

- (void)videoView:(id<RTCVideoRenderer>)videoView didChangeVideoSize:(CGSize)size {
    [_remoteVideoView videoSizeChanged:size];
}

#pragma mark - UIGestureRecognizerDelegate

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    return YES;
}


@end
