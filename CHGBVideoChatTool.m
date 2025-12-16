//
//  CHGBVideoChatTool.m

#import "CHGBVideoChatTool.h"
#import "CHGBVideoChatAlertTool.h"
#import "Reachability.h"
#import "CHGBVideoChatMsgTool.h"
#import "GBServiceMessageModel.h"
#import "GBVideoChatHeightTool.h"
#import "GBIMNetManager.h"
#import "GBServiceMessageModel.h"
#import "GBIMessageSendTool.h"

@import Gobelieve;
@import OASwift;

@interface CHGBVideoChatTool () <PeerMessageObserver, RTMessageObserver, RTCPeerConnectionDelegate, RTCDataChannelDelegate, RTCAudioSessionDelegate>

/// 是否是通话发起方
@property (nonatomic, assign) BOOL isSource;

/// 是否是通话接听方
@property (nonatomic, assign) BOOL isTarget;

/// 当前登录用户的IMUID
@property (nonatomic, assign) int64_t currentUID;

/// 构造WebRTC连接对象的工厂
@property (nonatomic, strong) RTCPeerConnectionFactory *factory;

/// 存储ice服务器地址的数组
@property (nonatomic, strong) NSMutableArray *iceServers;

/// 从本地数据通道接收到的数据
@property (nonatomic, strong) NSMutableData *channelData;

/// WebRTC的连接对象
@property (nonatomic, strong) RTCPeerConnection *connection;

/// 远程视频视图
@property (nonatomic, strong) UIView<RTCVideoRenderer> *remoteVideoView;

/// 本地视频视图
@property (nonatomic, strong) UIView<RTCVideoRenderer> *localVideoView;

/// 本地预览的视频分辨率尺寸
@property (nonatomic, assign) CGSize localVideoSize;

/// 可用的摄像头设备
@property (nonatomic, strong) NSArray<AVCaptureDevice *> *availableVideoDevice;

/// WebRTC的视频源
@property (nonatomic, strong) RTCVideoSource *videoSource;

/// 当前采集视频的设备
@property (nonatomic, strong) AVCaptureDevice *currentVideoDevice;

/// 当前的设备方向
@property (nonatomic, assign) WebRTCVideoDevicePosition cameraPosition;

/// 本地数据通道
@property (nonatomic, strong) RTCDataChannel *localDataChannel;

/// 远程数据通道
@property (nonatomic, strong) RTCDataChannel *remoteChannel;

/// 视频采集对象
@property (nonatomic, strong) RTCCameraVideoCapturer *videoCapturer;

/// 本地视频轨道
@property (nonatomic, strong) RTCVideoTrack *localVideoTrack;

/// 远程视频轨道
@property (nonatomic, strong) RTCVideoTrack *remoteVideoTrack;

/// WebRTC的音频会话
@property (nonatomic, strong) RTCAudioSession *audioSession;

/// PeerMessage的数据库管理对象
@property (nonatomic, strong) id<IMessageDB> messageDB;

/// 连接激活的标志，发起方在收到接听消息后设置为YES，接听方在收到offer后设置为YES
@property (nonatomic, assign) BOOL connectionActivated;

/// 第一次初始化后，WebRTC连接成功需要刷新UI的标志
@property (nonatomic, assign) BOOL needUpdateUI;

/// 接听方已经点击接听后设置为YES，为了防止RTMessage的脏数据对通话造成影响
@property (nonatomic, assign) BOOL isPickedUp;

/// 心跳的计时器名称，1s钟发送一次心跳
@property (nonatomic, copy) NSString *heartBeatTimerName;

/// 连接断开的计时器名称，30s内无心跳，执行该计时器的超时方法
@property (nonatomic, copy) NSString *disconnectTimerName;

/// 连接断开的时长，30s
@property (nonatomic, assign) NSInteger disconnectTime;

/// 当前连接断开的时长
@property (nonatomic, assign) NSInteger disconnectCount;

/// 是否在重连计时的标志（未用）
@property (nonatomic, assign) BOOL isReconnectCounting;

/// 重连的时长
@property (nonatomic, assign) NSInteger reconnectTime;

/// 重连的次数
@property (nonatomic, assign) NSInteger reconnectCount;

/// 静音的标志
@property (nonatomic, assign) BOOL isMute;

/// 音视频通话的字符串描述（未用）
@property (nonatomic, copy) NSString *chatTypeString;

/// 通话时长的计时器名称
@property (nonatomic, copy) NSString *chatTimerName;

/// 通话时长的秒数
@property (nonatomic, assign) NSInteger chatTimeCount;

/// 通话时长的字符串 00:01
@property (nonatomic, copy) NSString *chatTimeString;

/// 接听的计时器名称
@property (nonatomic, copy) NSString *responseTimerName;

/// 接听的时长，60s
@property (nonatomic, assign) NSInteger responseTime;

/// 当前接听的等待时长
@property (nonatomic, assign) NSInteger responseCount;

/// 正在关闭的标志
@property (nonatomic, assign) BOOL isClosing;

/// 网络状态的监听对象
//@property (nonatomic, strong) Reachability *networkReachability;

/// 最近的网络状态
@property (nonatomic, assign) NetworkStatus lastNetworkStatus;

/// 通话状态上报的计时器名称
@property (nonatomic, copy) NSString *reportTimerName;

/// 真实的音视频通话类型，如果发起通话时选择的是视频通话，中途切换到音频通话，结束信息显示的还是视频通话，但是该类型会根据当前通话类型实时变化
@property (nonatomic, assign) WebRTCChatType realChatType;

/// 重连的计时器名称
@property (nonatomic, copy) NSString *reconnectTimerName;

/// 是否需要重连
@property (nonatomic, assign) BOOL needReconnect;

/// 连接发起的时间
@property (nonatomic, assign) NSTimeInterval connectStartTime;

/// 连接成功的时间
@property (nonatomic, assign) NSTimeInterval connectEndTime;

@end

@implementation CHGBVideoChatTool

static CHGBVideoChatTool *_sharedInstance;

@dynamic sharedInstance;

#pragma mark - Property

+ (CHGBVideoChatTool *)sharedInstance {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        _sharedInstance = [[CHGBVideoChatTool alloc] init];
    });
    return _sharedInstance;
}

- (void)setNeedDeviceID:(BOOL)needDeviceID {
    _needDeviceID = needDeviceID;
    if (_needDeviceID) {
        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (ino64_t)(10 * NSEC_PER_SEC)), dispatch_get_global_queue(0, 0), ^{
            weakSelf.needDeviceID = NO;
        });
    }
}

#pragma mark - Init

- (void)initProperty {
    _needUpdateUI = YES;
    [[IMService instance] addRTMessageObserver:self];
    _audioSession = [RTCAudioSession sharedInstance];
    [_audioSession addDelegate:self];
    _messageDB = [PeerMessageDB instance];
    NSString *localUid = [CHGBSignatureModel localSignatureModel].uid;
    _currentUID = [localUid longLongValue];
    _isSource = [localUid isEqualToString:_sourceUID];
    _isTarget = !_isSource;
    _heartBeatTimerName = @"heartBeat";
    _disconnectTimerName = @"disconnect";
    _chatTimerName = @"chatTime";
    _responseTimerName = @"response";
    _reportTimerName = @"report";
    _reconnectTimerName = @"reconnect";
    _disconnectTime = 30;
    _disconnectCount = 1;
    _status = WebRTCVideoChatStatusInviting;
    _cameraPosition = WebRTCVideoDevicePositionFront;
    if (_chatType == WebRTCChatTypeAudio) {
        _isSpeaker = NO;
    } else {
        _isSpeaker = YES;
    }
    _isMute = NO;
    _chatTypeString = _chatType == WebRTCChatTypeVideo ? VideoChatString : AudioChatString;
    _chatTimeCount = 1;
    _responseTime = 60;
    _chatTimeString = @"00:01";
    _responseCount = 1;
    _localVideoSize = CGSizeZero;
    Reachability *networkReachability = [Reachability reachabilityForInternetConnection];
    [[NSNotificationCenter defaultCenter]addObserver:self selector:@selector(reachabilityStatusChange:) name:kReachabilityChangedNotification object:nil];
    [networkReachability startNotifier];
    _lastNetworkStatus = [networkReachability currentReachabilityStatus];
    _reconnectTime = 15;
    _reconnectCount = 1;
    _needReconnect = NO;
}

- (void)initPeerConnection {
    RTCInitializeSSL();
    RTCDefaultVideoDecoderFactory* decoderFactory = [[RTCDefaultVideoDecoderFactory alloc] init];
    RTCDefaultVideoEncoderFactory* encoderFactory = [[RTCDefaultVideoEncoderFactory alloc] init];
    _factory = [[RTCPeerConnectionFactory alloc] initWithEncoderFactory: encoderFactory
                                                        decoderFactory: decoderFactory];
    
    _iceServers = [NSMutableArray array];
    [_iceServers addObject:[self defaultSTUNServer]];
    
    RTCConfiguration* configuration = [[RTCConfiguration alloc] init];
    [configuration setIceServers:_iceServers];
    configuration.sdpSemantics = RTCSdpSemanticsUnifiedPlan;
    configuration.continualGatheringPolicy = RTCContinualGatheringPolicyGatherContinually;
//    configuration.audioJitterBufferMaxPackets = 80;
//    configuration.tcpCandidatePolicy = RTCTcpCandidatePolicyDisabled;
//    configuration.iceTransportPolicy = RTCIceTransportPolicyRelay;
//    configuration.bundlePolicy = RTCBundlePolicyMaxBundle;
    RTCMediaConstraints *constraints = self.defaultPeerConnContraints;
    
    _connection = [_factory peerConnectionWithConfiguration:configuration
                                        constraints:constraints
                                           delegate:nil];
    
    // 检查摄像头权限，麦克风权限
    [self checkVideoAndAudioPermission];
    
    // 配置音频会话
    if (_isSpeaker) {
        [self configSpeakerAudioSession];
    } else {
        [self configEarPhoneAudioSession];
    }
    
    // 配置Audio和Video的约束
    
    RTCMediaConstraints *audioConstraints = [[RTCMediaConstraints alloc] initWithMandatoryConstraints:nil optionalConstraints:nil];
    RTCAudioSource *audioSource = [_factory audioSourceWithConstraints:audioConstraints];
    RTCAudioTrack *audioTrack = [_factory audioTrackWithSource:audioSource trackId:@"audio0"];
    [_connection addTrack:audioTrack streamIds:@[@"stream"]];
    
    _videoSource = [_factory videoSource];
    [_videoSource adaptOutputFormatToWidth:378 height:820 fps:24];
    _videoCapturer = [[RTCCameraVideoCapturer alloc]initWithDelegate:_videoSource];
    _localVideoTrack = [_factory videoTrackWithSource:_videoSource trackId:@"video0"];
    [_connection addTrack:_localVideoTrack streamIds:@[@"stream"]];
    
    RTCDataChannelConfiguration *dataChannelConfiguration = [[RTCDataChannelConfiguration alloc] init];
    RTCDataChannel* dataChannel = [_connection dataChannelForLabel:@"WebRTCData" configuration:dataChannelConfiguration];
    dataChannel.delegate = self;
    _localDataChannel = dataChannel;
    
    _connection.delegate = self;
}

#pragma mark - Config

- (RTCIceServer *)defaultSTUNServer{
//    return [[RTCIceServer alloc] initWithURLStrings:@[@"stun:stun.l.google.com:19302",
//    @"stun:stun1.l.google.com:19302",
//    @"stun:stun2.l.google.com:19302",
//    @"stun:stun3.l.google.com:19302",
//    @"stun:stun4.l.google.com:19302"]];
    return [[RTCIceServer alloc] initWithURLStrings:@[@"turn:ice.ch999.cn:13478"] username:@"webrtc" credential:@"google"];
}

- (RTCMediaConstraints *)defaultPeerConnContraints{
    RTCMediaConstraints *constraints = [[RTCMediaConstraints alloc] initWithMandatoryConstraints:@{
        kRTCMediaConstraintsOfferToReceiveAudio:kRTCMediaConstraintsValueTrue
        ,kRTCMediaConstraintsOfferToReceiveVideo:kRTCMediaConstraintsValueTrue
        ,kRTCMediaConstraintsIceRestart:kRTCMediaConstraintsValueTrue
        ,kRTCMediaConstraintsAudioNetworkAdaptorConfig:kRTCMediaConstraintsValueTrue
        ,kRTCMediaConstraintsVoiceActivityDetection:kRTCMediaConstraintsValueTrue
        ,@"internalSctpDataChannels":kRTCMediaConstraintsValueTrue
    } optionalConstraints:@{@"DtlsSrtpKeyAgreement":kRTCMediaConstraintsValueTrue}];
    return constraints;
}

-(NSString *)base64EncodeString:(NSString *)string{
    //1、先转换成二进制数据
    NSData *data =[string dataUsingEncoding:NSUTF8StringEncoding];
    //2、对二进制数据进行base64编码，完成后返回字符串
    return [data base64EncodedStringWithOptions:0];
}
-(NSString *)base64DecodeString:(NSString *)string{
    //注意：该字符串是base64编码后的字符串
    //1、转换为二进制数据（完成了解码的过程）
    NSData *data=[[NSData alloc]initWithBase64EncodedString:string options:0];
    //2、把二进制数据转换成字符串
    return [[NSString alloc]initWithData:data encoding:NSUTF8StringEncoding];
}

#pragma mark - Public Method

+ (void)initWebRTCWithSourceID:(NSString *)sourceID TargetID:(NSString *)targetID chatType:(WebRTCChatType)chatType {
    [CHGBVideoChatTool sharedInstance].sourceUID = sourceID;
    [CHGBVideoChatTool sharedInstance].targetUID = targetID;
    [CHGBVideoChatTool sharedInstance].chatType = chatType;
    [CHGBVideoChatTool sharedInstance].realChatType = chatType;
    [[CHGBVideoChatTool sharedInstance] initProperty];
    [[CHGBVideoChatTool sharedInstance] initPeerConnection];
    // 工具类初始化之后，如果是接听方，开始接听未响应的计时和震动，60秒后未主动接听则关闭通话
    if ([[CHGBVideoChatTool sharedInstance] isTarget]) {
        [[CHGBVideoChatTool sharedInstance] startResponseTimer];
        [CHGBVideoChatAlertTool startLoopShake];
    }
    // 开始通话状态上报的计时器
    [[CHGBVideoChatTool sharedInstance] startReportTimer];
}

- (BOOL)hasVideoChatNow {
    return _remoteVideoView != nil && _localVideoView != nil && _delegate != nil;
}

- (void)startPreviewWithVideoView:(UIView<RTCVideoRenderer> *)videoView {
    _localVideoView = videoView;
    [self startCameraPreview];
}

- (void)setRemoteVideoView:(UIView<RTCVideoRenderer> *)videoView {
    _remoteVideoView = videoView;
}

- (void)prepareSendVideoChatInvite {
    if (_chatType == WebRTCChatTypeVideo) {
        if (_lastNetworkStatus == ReachableViaWWAN) {
            // 如果当前网络是移动网络，就弹出使用移动网络进行通话的对话框
            if (_delegate && [_delegate respondsToSelector:@selector(alertWWANChatConfirm)]) {
                [_delegate alertWWANChatConfirm];
            }
        } else if (_lastNetworkStatus == ReachableViaWiFi) {
            [self sendVideoChatInviteMessageWithChatType:_chatType];
        } else {
            if (_delegate && [_delegate respondsToSelector:@selector(toastAlertWithMessage:)]) {
                [_delegate toastAlertWithMessage:@"当前网络已断开，无法进行音视频通话"];
            }
        }
    } else {
        [self sendVideoChatInviteMessageWithChatType:_chatType];
    }
}

- (void)checkNeedShowWWANConfirm {
    if (_lastNetworkStatus == ReachableViaWWAN && _chatType == WebRTCChatTypeVideo) {
        if (_isTarget && _delegate && [_delegate respondsToSelector:@selector(alertWWANChatConfirm)]) {// 接听方处于4G网络弹出确认
            [_delegate alertWWANChatConfirm];
        }
    } else if (_lastNetworkStatus == NotReachable) {
        if (_delegate && [_delegate respondsToSelector:@selector(alertWithMessage:)]) {
            [_delegate alertWithMessage:@"网络断开"];
        }
    }
}

- (void)switchCamera {
    if (_cameraPosition == WebRTCVideoDevicePositionFront) {
        _cameraPosition = WebRTCVideoDevicePositionBack;
    } else {
        _cameraPosition = WebRTCVideoDevicePositionFront;
    }
    [_videoCapturer stopCaptureWithCompletionHandler:^{
        [self startCameraPreview];
    }];
}

- (void)switchSpeakerOn{
    _isSpeaker = YES;
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        NSError* error;
        [self->_audioSession lockForConfiguration];
        [self->_audioSession setCategory:AVAudioSessionCategoryPlayAndRecord withOptions:AVAudioSessionCategoryOptionDefaultToSpeaker error:&error];
        [self->_audioSession setMode:AVAudioSessionModeVoiceChat error:&error];
        [self->_audioSession overrideOutputAudioPort:AVAudioSessionPortOverrideSpeaker error:&error];
        [self->_audioSession setActive:YES error:&error];
        [self->_audioSession unlockForConfiguration];
        if (error != nil) {
            NSLog(@"open speaker fail error is %@", error.localizedDescription);
        }
    });
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([self.delegate respondsToSelector:@selector(speakerSwitchedOn)]) {
            [self.delegate speakerSwitchedOn];
        }
    });
}

- (void)switchSpeakerOff{
    _isSpeaker = NO;
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        NSError* error;
        [self->_audioSession lockForConfiguration];
        [self->_audioSession setCategory:AVAudioSessionCategoryPlayAndRecord withOptions:AVAudioSessionCategoryOptionMixWithOthers error:&error];
        [self->_audioSession setMode:AVAudioSessionModeVoiceChat error:&error];
        [self->_audioSession overrideOutputAudioPort:AVAudioSessionPortOverrideNone error:&error];
        [self->_audioSession setActive:YES error:&error];
        [self->_audioSession unlockForConfiguration];
        if (error != nil) {
            NSLog(@"off speaker fail error is %@", error.localizedDescription);
        }
    });
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([self.delegate respondsToSelector:@selector(speakerSwitchedOff)]) {
            [self.delegate speakerSwitchedOff];
        }
    });
}

- (void)mute {
    [self setAudioEnable:NO];
    if ([_delegate respondsToSelector:@selector(didMute)]) {
        [_delegate didMute];
    }
}

- (void)unmute {
    [self setAudioEnable:YES];
    if ([_delegate respondsToSelector:@selector(didUnmute)]) {
        [_delegate didUnmute];
    }
}

/**
 * 切换视频通话到语音通话的方法，该方法适用于拨打方，接听方和接听和未接听状态，所以需要根据不同状态来区分
 * 设置开启扬声器模式为NO，通话类型设置为音频
 * 上报通话状态，关闭扬声器
 * 如果是发起方，还未接听，停止播放提示音，开始使用听筒播放提示音，发送切到语音通话的消息
 * 如果已经接听则只发送切到语音通话的消息
 * 如果是接听方，还未接听的话，发送语音接听消息，设置已经接听的标志为YES
 * 如果是已经连接则只发送切到语音通话的消息
 * 最后通知UI更新到音频通话的状态
 */
- (void)switchVideoChatToAudioChat {
    _isSpeaker = NO;
    //_chatType = WebRTCChatTypeAudio;
    _realChatType = WebRTCChatTypeAudio;
    [self reportVideoChatStatusWithStatus:1];
    [self switchSpeakerOff];
    if ([_delegate respondsToSelector:@selector(speakerSwitchedOff)]) {
        [_delegate speakerSwitchedOff];
    }
    if (_isSource) {
        // 还未接听
        if (_status == WebRTCVideoChatStatusInviting) {
            [CHGBVideoChatAlertTool stopPlay];
            [CHGBVideoChatAlertTool startLoopPlayVideoChatEarPhone];
            [[CHGBVideoChatTool sharedInstance] sendRTSwitchToAudio];
        } else if (_status == WebRTCVideoChatStatusConnected) {
            [[CHGBVideoChatTool sharedInstance] sendRTSwitchToAudio];
        }
    } else {
        // 还未接听
        if (_status == WebRTCVideoChatStatusInviting) {
            [[CHGBVideoChatTool sharedInstance] sendRTPickupWithType:WebRTCChatTypeAudio];
            _isPickedUp = YES;
        } else if (_status == WebRTCVideoChatStatusConnected) { // 已经接听
            [[CHGBVideoChatTool sharedInstance] sendRTSwitchToAudio];
        }
    }
    if ([_delegate respondsToSelector:@selector(switchVideoUIToAudioUI)]) {
        [_delegate switchVideoUIToAudioUI];
    }
    [_videoCapturer stopCapture];
}

- (void)destroyCurrent {
    _needUpdateUI = NO;
    _connectionActivated = NO;
    _isPickedUp = NO;
    [[IMService instance] removeRTMessageObserver:self];
    [_audioSession removeDelegate:self];
    [[CHGCDTimerManager sharedInstance] cancelTimerWithName:_heartBeatTimerName];
    [[CHGCDTimerManager sharedInstance] cancelTimerWithName:_disconnectTimerName];
    [[CHGCDTimerManager sharedInstance] cancelTimerWithName:_chatTimerName];
    [[CHGCDTimerManager sharedInstance] cancelTimerWithName:_responseTimerName];
    [[CHGCDTimerManager sharedInstance] cancelTimerWithName:_reportTimerName];
    [[CHGCDTimerManager sharedInstance] cancelTimerWithName:_reconnectTimerName];
    _isSource = NO;
    _isTarget = NO;
    _currentUID = 0;
    [_iceServers removeAllObjects];
    _iceServers = nil;
    _factory = nil;
    _connection = nil;
    [_remoteVideoView removeFromSuperview];
    _remoteVideoView = nil;
    [_localVideoView removeFromSuperview];
    _localVideoView = nil;
    _cameraPosition = WebRTCVideoDevicePositionFront;
    _localDataChannel = nil;
    _remoteChannel = nil;
    _videoCapturer = nil;
    _localVideoTrack = nil;
    _remoteVideoTrack = nil;
    _disconnectCount = 1;
    _isReconnectCounting = NO;
    _isSpeaker = NO;
    _isMute = NO;
    _chatTypeString = @"videoChat";
    _chatTimeCount = 1;
    _chatTimeString = @"00:01";
    _responseCount = 1;
    _isClosing = NO;
    _localVideoSize = CGSizeZero;
    _lastNetworkStatus = NotReachable;
    [[NSNotificationCenter defaultCenter] removeObserver:self name:kReachabilityChangedNotification object:nil];
    //_networkReachability = nil;
    _reconnectCount = 1;
    _needReconnect = NO;
    _refreshDelegate = nil;
    _videoSource = nil;
    [CHGBVideoChatAlertTool stopPlay];
    _connectStartTime = 0;
    _connectEndTime = 0;
}

#pragma mark - Permission

- (void)checkVideoAndAudioPermission {
    AVAuthorizationStatus audioAuth = [AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeAudio];
    if (audioAuth != AVAuthorizationStatusAuthorized) {
        [AVCaptureDevice requestAccessForMediaType:AVMediaTypeAudio completionHandler:^(BOOL granted) {
            if (!granted) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    if ([self.delegate respondsToSelector:@selector(toastAlertWithMessage:)]) {
                        [self.delegate toastAlertWithMessage:@"麦克风权限未开启"];
                    }
                });
            }
        }];
    }
    AVAuthorizationStatus videoAuth = [AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeVideo];
    if (videoAuth != AVAuthorizationStatusAuthorized) {
        [AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo completionHandler:^(BOOL granted) {
            if (!granted) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    if ([self.delegate respondsToSelector:@selector(toastAlertWithMessage:)]) {
                        [self.delegate toastAlertWithMessage:@"相机权限未开启"];
                    }
                });
            }
        }];
    }
}

#pragma mark - Private Method

/**
 * 开始进行视频采集和预览，本地的视频采集默认使用前置摄像头和1080p分辨率，如果前置摄像头不支持该分辨率则使用最大支持的分辨率
 * 该分辨率不影响远程视频流的分辨率，获取到本地的视频尺寸后会调用代理方法设置本地视频视图的视频尺寸，防止拉伸
 */
- (void)startCameraPreview {
    _availableVideoDevice = [RTCCameraVideoCapturer captureDevices];
    AVCaptureDevicePosition position = _cameraPosition == WebRTCVideoDevicePositionFront ? AVCaptureDevicePositionFront : AVCaptureDevicePositionBack;
    for (AVCaptureDevice *obj in _availableVideoDevice) {
        if (obj.position == position) {
            _currentVideoDevice = obj;
            break;
        }
    }
    if (_currentVideoDevice){
        __block AVCaptureDeviceFormat *format;
        [[RTCCameraVideoCapturer supportedFormatsForDevice:_currentVideoDevice] enumerateObjectsUsingBlock:^(AVCaptureDeviceFormat * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
            CMVideoDimensions dimension = CMVideoFormatDescriptionGetDimensions(obj.formatDescription);
            if (dimension.width == 1920 && dimension.height == 1080) {
                format = obj;
                *stop = YES;
            }
        }];
        if (format == nil) {
            format = [[RTCCameraVideoCapturer supportedFormatsForDevice:_currentVideoDevice] lastObject];
        }
        NSLog(@"format is %@ and format descriptionRef is %@", [format description], format.formatDescription);
        CMVideoDimensions dimension = CMVideoFormatDescriptionGetDimensions(format.formatDescription);
        _localVideoSize = CGSizeMake(dimension.height, dimension.width);
        if (_delegate && [_delegate respondsToSelector:@selector(localVideoResolutionChanged:)]) {
            [_delegate localVideoResolutionChanged:_localVideoSize];
        }
        CGFloat fps = [[format videoSupportedFrameRateRanges] firstObject].maxFrameRate;
        __weak RTCCameraVideoCapturer *weakCapture = _videoCapturer;
        
        [weakCapture startCaptureWithDevice:_currentVideoDevice format:format fps:fps completionHandler:^(NSError * error) {
            
        }];
        [_localVideoTrack addRenderer:_localVideoView];
    }
}

- (void)webRTCReconnect {
    NSLog(@"正在重连");
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (ino64_t)(5 * NSEC_PER_SEC)), dispatch_get_global_queue(0, 0), ^{
        [self startReconnectTimer];
    });
}

- (void)reachabilityStatusChange:(NSNotification *)sender {
    Reachability *reachability = (Reachability *)[sender object];
    NetworkStatus currentReachability = [reachability currentReachabilityStatus];
    
    if (currentReachability == ReachableViaWiFi || currentReachability == ReachableViaWWAN) {
        BOOL isWWAN = currentReachability == ReachableViaWWAN;
        if (_lastNetworkStatus == NotReachable) {
            // 网络连通
            NSLog(@"网络连通");
        } else if (_lastNetworkStatus == ReachableViaWiFi && isWWAN) {
            // WIFI 切移动网络
            NSLog(@"WIFI 切移动网络");
            if (_delegate && [_delegate respondsToSelector:@selector(alertWithMessage:)]) {
                [_delegate alertWithMessage:@"当前网络状况不佳,无法保证通话质量"];
            }
        } else if (_lastNetworkStatus == ReachableViaWWAN && !isWWAN) {
            // 移动网络切WIFI
            NSLog(@"移动网络切WIFI");
        }
    } else {
        if (_lastNetworkStatus != NotReachable) {
            // 网络断开
            NSLog(@"网络断开");
            if (_delegate && [_delegate respondsToSelector:@selector(alertWithMessage:)]) {
                [_delegate alertWithMessage:@"网络断开"];
            }
        }
    }
    _lastNetworkStatus = currentReachability;
}

#pragma mark - Audio Session

- (void)configSpeakerAudioSession{
    NSError *error;
    [_audioSession lockForConfiguration];
    [_audioSession setCategory:AVAudioSessionCategoryPlayAndRecord withOptions:AVAudioSessionCategoryOptionDefaultToSpeaker error:&error];
    [_audioSession setMode:AVAudioSessionModeVoiceChat error:&error];
    [_audioSession setActive:YES error:&error];
    [_audioSession unlockForConfiguration];
    
    if (error != nil) {
        NSLog(@"config speaker audio session fail error is %@", error.localizedDescription);
    }
    NSLog(@"audio speaker session category is %@ and mode is %@", [_audioSession.category description], [_audioSession.mode description]);
}

- (void)configEarPhoneAudioSession{
    NSError *error;
    [_audioSession lockForConfiguration];
    [_audioSession setCategory:AVAudioSessionCategoryPlayAndRecord withOptions:AVAudioSessionCategoryOptionMixWithOthers error:&error];
    [_audioSession setMode:AVAudioSessionModeVoiceChat error:&error];
    [_audioSession setActive:YES error:&error];
    [_audioSession unlockForConfiguration];
    
    if (error != nil) {
        NSLog(@"config ear phone audio session fail error is %@", error.localizedDescription);
    }
    NSLog(@"audio ear phone session category is %@ and mode is %@", [_audioSession.category description], [_audioSession.mode description]);
}



- (void)setAudioEnable:(BOOL)enable {
    NSMutableArray<RTCAudioTrack*> *audioTrakcs = [NSMutableArray array];
    [_connection.transceivers enumerateObjectsUsingBlock:^(RTCRtpTransceiver * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
        if ([obj.sender.track isKindOfClass:RTCAudioTrack.class]) {
            [audioTrakcs addObject:(RTCAudioTrack*)obj.sender.track];
        }
    }];
    if (audioTrakcs != nil && audioTrakcs.count > 0) {
        [audioTrakcs enumerateObjectsUsingBlock:^(RTCAudioTrack * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
            obj.isEnabled = enable;
        }];
    }
}

#pragma mark - Send Message

- (void)sendOffer {
    __weak typeof(self) weakSelf = self;
    [self->_connection offerForConstraints:[self defaultPeerConnContraints] completionHandler:^(RTCSessionDescription * _Nullable sdp, NSError * _Nullable error) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (strongSelf == nil) {
            return;
        }
        [strongSelf->_connection setLocalDescription:sdp completionHandler:^(NSError * _Nullable error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                NSLog(@"send offer sdp is %@", sdp.sdp);
                [[CHGBVideoChatTool sharedInstance] sendRTOfferWithOfferSDP:[weakSelf base64EncodeString:sdp.sdp]];
                weakSelf.connectStartTime = NSDate.date.timeIntervalSince1970;
            });
        }];
        strongSelf->_status = WebRTCVideoChatStatusMediaNegotiate;
    }];
}

- (void)sendAnswer {
    __weak typeof(self) weakSelf = self;
    [self->_connection answerForConstraints:[self defaultPeerConnContraints] completionHandler:^(RTCSessionDescription * _Nullable sdp, NSError * _Nullable error) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        [strongSelf->_connection setLocalDescription:sdp completionHandler:^(NSError * _Nullable error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                NSLog(@"send answer sdp is %@", sdp.sdp);
                [[CHGBVideoChatTool sharedInstance] sendRTAnswerWithAnswerSDP:[weakSelf base64EncodeString:sdp.sdp]];
            });
        }];
    }];
}

/**
 * 接听方接听的方法
 * 已接听标志设置YES，发送接听消息，停止震动，播放接听提示音，同时提示连接中
 */
- (void)sendTargetJoind {
    _isPickedUp = YES;
    [[CHGBVideoChatTool sharedInstance] sendRTPickupWithType:_chatType];
    [CHGBVideoChatAlertTool stopPlay];
    [[CHAudioPlayer sharedInstance] playHangUp];
    if ([_delegate respondsToSelector:@selector(steadyToastAlertWithMessage:)]) {
        [_delegate steadyToastAlertWithMessage:@"连接中"];
    }
}

/**
 * 接听方拒绝通话的方法
 * 正在关闭标志设置为YES，停止震动，播放挂断提示音，发送拒绝信息
 * 停止通话状态上报计时器，上报通话状态为空闲
 * 如果是接听方，标记下一条通话结束信息为已读
 * 在关闭前提示已拒绝
 */
- (void)sendDecline {
    if (_isClosing) {
        return;
    }
    
    _isClosing = YES;
    [CHGBVideoChatAlertTool stopPlay];
    [[CHAudioPlayer sharedInstance] playHangUp];
    [[CHGBVideoChatTool sharedInstance] sendRTReject];
    [self stopReportTimer];
    [self reportVideoChatStatusWithStatus:0];
    if (_isTarget) {
        [CHGBVideoChatMsgTool setNextTimeWontAdd:YES];
    }
//    else {
//        [[CHGBVideoChatTool sharedInstance] sendVideoChatEndMessageWithChatType:_chatType Content:@"对方已拒绝" SendCompleteBlock:^(IMessage * _Nonnull message) {
//            [self sendPeerMessage:message];
//        }];
//    }
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([self.delegate respondsToSelector:@selector(needCloseView)]) {
            //[self.delegate needCloseView];
            [self.delegate needCloseViewWithMessage:@"已拒绝，聊天结束"];
        }
    });
}

/**
 * 通话发起方取消通话的方法
 * 正在关闭标志设置为YES
 * 停止播放提示音，播放挂断提示音
 * 发送取消信息
 * 停止通话状态上报计时器，上报通话状态为空闲
 * 发送已取消的通话结束信息
 * 关闭页面并提示通话已取消
 */
- (void)sendCancel {
    if (_isClosing) {
        return;
    }
    
    _isClosing = YES;
    [CHGBVideoChatAlertTool stopPlay];
    [[CHAudioPlayer sharedInstance] playHangUp];
    [[CHGBVideoChatTool sharedInstance] sendRTCancel];
    [self stopReportTimer];
    [self reportVideoChatStatusWithStatus:0];
    if (_isSource) {
        [[CHGBVideoChatTool sharedInstance] sendVideoChatEndMessageWithChatType:_chatType Content:@"已取消" SendCompleteBlock:^(IMessage * _Nonnull message) {
            [self sendPeerMessage:message];
        }];
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([self.delegate respondsToSelector:@selector(needCloseViewWithMessage:)]) {
            //[self.delegate needCloseView];
            [self.delegate needCloseViewWithMessage:@"通话已取消"];
        }
    });
    
}

/**
 * 接听方，发起方通话挂断的方法
 * 正在关闭标志设置为YES
 * 停止播放提示音，播放挂断提示音
 * 停止通话状态上报计时器，上报通话状态为空闲
 * 如果是接听方，标记接下来的一条通话结束信息为已读
 * 如果是发起方，则发送通话时长的通话结束信息
 * 关闭页面并提示通话结束
 */
- (void)sendChatEnd {
    if (_isClosing) {
        return;
    }
    
    _isClosing = YES;
    [CHGBVideoChatAlertTool stopPlay];
    [[CHAudioPlayer sharedInstance] playHangUp];
    [[CHGBVideoChatTool sharedInstance] sendRTHangup];
    [self stopReportTimer];
    [self reportVideoChatStatusWithStatus:0];
    if (_isTarget) {
        [CHGBVideoChatMsgTool setNextTimeWontAdd:YES];
    } else {
        NSString *endString = [NSString stringWithFormat:@"通话时长%@",_chatTimeString];
        [[CHGBVideoChatTool sharedInstance] sendVideoChatEndMessageWithChatType:_chatType Content:endString SendCompleteBlock:^(IMessage * _Nonnull message) {
            [self sendPeerMessage:message];
        }];
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([self.delegate respondsToSelector:@selector(needCloseViewWithMessage:)]) {
            [self.delegate needCloseViewWithMessage:@"通话结束"];
        }
    });
}

/**
 * 被踢情况下，结束通话的方法
 * 正在关闭标志设置为YES
 * 停止通话状态上报计时器，上报通话状态为空闲
 * 停止播放提示音，播放挂断提示音
 * 如果是发起方，需要发送完通话时长结束消息后再调用发送完成的Block
 * 如果是接听发则直接调用发送完成的Block
 * 提示通话结束并关闭页面
 */
- (void)sendChatEndWithCompleteBlock:(void(^)(void))completeBlock {
    if (_isClosing) {
        return;
    }
    
    [self stopReportTimer];
    [self reportVideoChatStatusWithStatus:0];
    _isClosing = YES;
    [CHGBVideoChatAlertTool stopPlay];
    [[CHAudioPlayer sharedInstance] playHangUp];
    [[CHGBVideoChatTool sharedInstance] sendRTHangup];
    if (_isSource) {
        NSString *endString = [NSString stringWithFormat:@"通话时长%@",_chatTimeString];
        [[CHGBVideoChatTool sharedInstance] sendVideoChatEndMessageWithChatType:_chatType Content:endString SendCompleteBlock:^(IMessage * _Nonnull message) {
            [self sendPeerMessage:message];
            if (completeBlock) {
                completeBlock();
            }
        }];
    } else {
        if (completeBlock) {
            completeBlock();
        }
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([self.delegate respondsToSelector:@selector(needCloseViewWithMessage:)]) {
            [self.delegate needCloseViewWithMessage:@"通话结束"];
        }
    });
}

/**
 * 心跳超时后，提示连接失败结束通话的方法
 * 停止播放提示音，播放挂断提示音
 * 发送挂断消息，上报通话状态
 * 如果是发起方，则发送连接失败的通话结束消息，提示连接失败并关闭页面
 * 如果是接听方，则直接提示连接失败并关闭页面
 */
- (void)sendChatDisconnected {
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        [CHGBVideoChatAlertTool stopPlay];
        [[CHAudioPlayer sharedInstance] playHangUp];
        [[CHGBVideoChatTool sharedInstance] sendRTHangup];
        [weakSelf reportVideoChatStatusWithStatus:0];
        if (self->_isSource) {
            [[CHGBVideoChatTool sharedInstance] sendVideoChatEndMessageWithChatType:self->_chatType Content:@"连接失败" SendCompleteBlock:^(IMessage * _Nonnull message) {
                [weakSelf sendPeerMessage:message];
                if ([weakSelf.delegate respondsToSelector:@selector(needCloseViewWithMessage:)]) {
                    [weakSelf.delegate needCloseViewWithMessage:@"连接失败"];
                }
            }];
        } else {
            if ([weakSelf.delegate respondsToSelector:@selector(needCloseViewWithMessage:)]) {
                [weakSelf.delegate needCloseViewWithMessage:@"连接失败"];
            }
        }
    });
}

- (void)sendPeerMessage:(IMessage *)message {
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        IMMessage *im = [[IMMessage alloc] init];
        im.sender = message.sender;
        im.receiver = message.receiver;
        im.msgLocalID = message.msgLocalID;
        im.isText = YES;
        im.content = message.rawContent;
        im.plainContent = message.rawContent;
        [[IMService instance] sendPeerMessageAsync:im];
        // NSLog(@"video chat tool send message %@", im.content);
    });
}

- (void)sendRTMessageWithDic:(NSDictionary *)dic{
    NSString *fromID;
    NSString *toID;
    NSString *localUID = [CHGBSignatureModel localSignatureModel].uid;
    
    if ([localUID isEqualToString:[CHGBVideoChatTool sharedInstance].sourceUID]) {
        fromID = [CHGBVideoChatTool sharedInstance].sourceUID;
        toID = [CHGBVideoChatTool sharedInstance].targetUID;
    } else {
        fromID = [CHGBVideoChatTool sharedInstance].targetUID;
        toID = [CHGBVideoChatTool sharedInstance].sourceUID;
    }
    
    RTMessage *rtm = [[RTMessage alloc] init];
    [rtm setSender:fromID.longLongValue];
    [rtm setReceiver:toID.longLongValue];
    [rtm setContent:dic.mj_JSONString];
    [[IMService instance] sendRTMessage:rtm];
    // NSLog(@"send RTMessage sender is %@ and receiver is %@ and message is %@", fromID, toID, rtm.content);
}

- (void)sendHeartBeat {
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        NSDictionary *dictionary = @{@"cmd": weakSelf.heartBeatTimerName};
        NSData* messageData = [NSJSONSerialization dataWithJSONObject:dictionary options:NSJSONWritingPrettyPrinted error:nil];
        RTCDataBuffer *buffer = [[RTCDataBuffer alloc] initWithData:messageData isBinary:NO];
        BOOL success = [self.remoteChannel sendData:buffer];
        if (success){
            NSLog(@"send heartBeat Success = %@", dictionary);
        }else{
            NSLog(@"Send heartBeat Failed");
        }
    });
}

#pragma mark - Config Message Body

- (void)configureMessageBodyWith:(IMessage *)message extraDic:(NSDictionary *)customExtraDic placeStr:(NSString *)placeStr{
    NSString *fromID;
    NSString *toID;
    NSString* localUID = [CHGBSignatureModel localSignatureModel].uid;
    
    if ([localUID isEqualToString:[CHGBVideoChatTool sharedInstance].sourceUID]) {
        fromID = [CHGBVideoChatTool sharedInstance].sourceUID;
        toID = [CHGBVideoChatTool sharedInstance].targetUID;
    } else {
        fromID = [CHGBVideoChatTool sharedInstance].targetUID;
        toID = [CHGBVideoChatTool sharedInstance].sourceUID;
    }
    
    [message setSender:fromID.longLongValue];
    [message setReceiver:toID.longLongValue];
    [message setHaveRead:NO];
    [message setReadUUID:[self uuidString]];
    
    NSDictionary *extraDic = [[NSDictionary alloc] initWithDictionary:customExtraDic];
    NSDictionary *msg_body = @{
        @"text" : placeStr ?: @"",
        @"extras" : extraDic ?: @{},
    };
    
    NSDictionary *messageDic = @{
        @"version" : @3,
        @"target_type" : @"single",
        @"xtenant" : @([CHGBSignatureModel localSignatureModel].xtenant),
        @"target_uid" : toID,
        @"from_uid" : fromID,
        @"target_id" : @"",
        @"from_type" : @"user",
        @"from_id" : [NSString stringWithFormat:@"n_staff_%@", USER],
        @"msg_type" : @"text",
        @"msg_uuid" : message.readUUID,
        @"msg_body" : msg_body,
    };
    
    MessageTextContent *textContent = [[MessageTextContent alloc] initWithTextDic:messageDic];
    [message setContent:textContent];
    [message setRawContent:textContent.raw];
    [message setTimestamp:[self getNowTimeTimestamp]];
    [message setIsOutgoing:YES];
    [self loadMessageLineHeightWith:message];
}

- (CGFloat)loadMessageLineHeightWith:(IMessage *)message {
    GBServiceMessageModel *messageModel = [[GBServiceMessageModel alloc] init];
    if (message.rawContent) {
        NSData *jsonData = [message.rawContent dataUsingEncoding:NSUTF8StringEncoding];
        NSDictionary *dic = [NSJSONSerialization JSONObjectWithData:jsonData options:NSJSONReadingMutableLeaves error:nil];
        messageModel = [GBServiceMessageModel mj_objectWithKeyValues:dic];
    }
    NSString *typeStr = messageModel.msg_body.extras.type;
    if ([typeStr isEqualToString:@"videoChat"]) {
        if (message.manualWidth > 0 && message.manualHeight > 0 && message.lineHeight > 0) {
            return message.lineHeight;
        }else{
            CGFloat height = [[GBVideoChatHeightTool sharedTool] getVideoChatTextHeightWithMessage:messageModel].height;
            CGFloat width = [[GBVideoChatHeightTool sharedTool] getVideoChatTextHeightWithMessage:messageModel].width;
            CGFloat lineHeight = [[GBVideoChatHeightTool sharedTool] getVideoChatLineHeightWithMessage:message];
            
            [message setManualWidth:width];
            [message setManualHeight:height];
            [message setLineHeight:lineHeight];
            return lineHeight;
        }
    }
    else if (message.type == MESSAGE_TIME_BASE) {
        return 40;
    }else{
        return message.lineHeight;
    }
}

- (NSInteger)getNowTimeTimestamp {
    NSDate *datenow = [NSDate date];//现在时间,你可以输出来看下是什么格式
    NSString *timeSp = [NSString stringWithFormat:@"%ld", (long)([datenow timeIntervalSince1970]*1000)];
    return [timeSp integerValue];
}

- (NSString *)uuidString{
    CFUUIDRef uuid_ref = CFUUIDCreate(NULL);
    CFStringRef uuid_string_ref= CFUUIDCreateString(NULL, uuid_ref);
    NSString *uuid = [NSString stringWithString:(__bridge NSString *)uuid_string_ref];
    CFRelease(uuid_ref);
    CFRelease(uuid_string_ref);
    return [uuid lowercaseString];
}

- (NSString *)getPlatForm {
    NSDictionary *infoDic = [[NSBundle mainBundle] infoDictionary];
    NSString *appVersion = [infoDic objectForKey:@"CFBundleShortVersionString"];
    return [NSString stringWithFormat:@"iOS/%@",appVersion];
}

- (BOOL)saveMessage:(IMessage*)msg {
    __weak typeof(self) weakSelf = self;
    dispatch_async(GBIMessageSendTool.peerDBQueue, ^{
        [weakSelf.messageDB saveMessage:msg];
    });
    return YES;
}

- (GBServiceMessageModel *)getMessageModelWith:(IMessage *)message {
    if (message.rawContent) {
        NSData *jsonData = [message.rawContent dataUsingEncoding:NSUTF8StringEncoding];
        NSDictionary *dic = [NSJSONSerialization JSONObjectWithData:jsonData options:NSJSONReadingMutableLeaves error:nil];
        GBServiceMessageModel *messageModel = [GBServiceMessageModel mj_objectWithKeyValues:dic];
        return messageModel;
    }else{
        return nil;
    }
}

- (NSString *)getVideoChatMessageChatTypeWith:(IMessage *)message{
    if (message.rawContent) {
        NSData *jsonData = [message.rawContent dataUsingEncoding:NSUTF8StringEncoding];
        NSDictionary *dic = [NSJSONSerialization JSONObjectWithData:jsonData options:NSJSONReadingMutableLeaves error:nil];
        GBServiceMessageModel *messageModel = [GBServiceMessageModel mj_objectWithKeyValues:dic];
        return messageModel.msg_body.extras.type;
    }else{
        return 0;
    }
}

- (void)sendVideoChatMessageWithChatType:(NSString *)chatType
                               ChatOrder:(NSInteger)chatOrder
                                 Content:(NSString *)content
                       sendCompleteBlock:(sendVideoChatMessageCompleteBlock)sendCompleteBlock{
    if (content == nil) {
        NSLog(@"消息不能为空");
        return;
    }
    
    IMessage *im = [[IMessage alloc] init];
    NSDictionary *extraDic = @{
        @"version"       : @3,
        @"platform"      : [self getPlatForm],
        @"type"          : chatType,
        @"chatOrder"     : @(chatOrder),
        @"content"       : content,
        @"ios_push_tips" : [NSString stringWithFormat:@"n_staff_%@|%@", USER, @"staff_staff"]
    };
    [self configureMessageBodyWith:im extraDic:extraDic placeStr: self.chatType == WebRTCChatTypeVideo ? @"视频聊天消息" : @"音频聊天消息"];
    if (sendCompleteBlock != nil) {
        sendCompleteBlock(im);
    }
}

- (void)sendVideoChatMessageSavedWithChatType:(NSString *)chatType
                                    ChatOrder:(NSInteger)chatOrder
                                      Content:(NSString *)content
                            sendCompleteBlock:(sendVideoChatMessageCompleteBlock)sendCompleteBlock{
    if (content == nil) {
        NSLog(@"消息不能为空");
        return;
    }
    
    IMessage *im = [[IMessage alloc] init];
    NSDictionary *extraDic = @{
        @"version"       : @3,
        @"platform"      : [self getPlatForm],
        @"type"          : chatType,
        @"chatOrder"     : @(chatOrder),
        @"content"       : content,
        @"ios_push_tips" : [NSString stringWithFormat:@"n_staff_%@|%@", USER, @"staff_staff"]
    };
    [self configureMessageBodyWith:im extraDic:extraDic placeStr:self.chatType == WebRTCChatTypeVideo ? @"视频聊天消息" : @"音频聊天消息"];
    [self saveMessage:im];
    if (sendCompleteBlock != nil) {
        sendCompleteBlock(im);
    }
}

#pragma mark - New Logic

- (NSInteger)getVideoChatTypeWithIMessage:(IMessage *)message {
    if (message.rawContent) {
        NSData *jsonData = [message.rawContent dataUsingEncoding:NSUTF8StringEncoding];
        NSDictionary *dic = [NSJSONSerialization JSONObjectWithData:jsonData options:NSJSONReadingMutableLeaves error:nil];
        GBServiceMessageModel *messageModel = [GBServiceMessageModel mj_objectWithKeyValues:dic];
        NSString *contentString = messageModel.msg_body.extras.content;
        if (contentString == nil || [contentString isEqualToString:@""]) {
            return 0;
        }
        
        NSDictionary *contentDic = [contentString mj_JSONObject];
        if ([NSDictionary isEmptyDictionary:contentDic]) {
            return 0;
        }
        
        if (contentDic[@"type"] == nil) {
            return 0;
        }
        
        NSInteger type = [contentDic[@"type"] integerValue];
        return type;
    }else{
        return 0;
    }
}

- (NSString *)getVideoChatCmdWithIMessage:(IMessage *)message {
    if (message.rawContent) {
        NSData *jsonData = [message.rawContent dataUsingEncoding:NSUTF8StringEncoding];
        NSDictionary *dic = [NSJSONSerialization JSONObjectWithData:jsonData options:NSJSONReadingMutableLeaves error:nil];
        GBServiceMessageModel *messageModel = [GBServiceMessageModel mj_objectWithKeyValues:dic];
        NSString *contentString = messageModel.msg_body.extras.content;
        if (contentString == nil || [contentString isEqualToString:@""]) {
            return 0;
        }
        
        NSDictionary *contentDic = [contentString mj_JSONObject];
        if ([NSDictionary isEmptyDictionary:contentDic]) {
            return @"";
        }
        
        if (contentDic[@"cmd"] == nil) {
            return @"";
        }
        
        NSString *cmd = (NSString *)contentDic[@"cmd"];
        return cmd;
    }else{
        return @"";
    }
}

- (void)sendVideoChatInviteMessageWithChatType:(WebRTCChatType)chatType{
    NSDictionary *contentDic = @{
        @"type": chatType == WebRTCChatTypeVideo ? @1 : @2,
        @"cmd": @"call",
        @"content": chatType == WebRTCChatTypeVideo ? @"视频聊天邀请" : @"音频聊天邀请"
    };
    
    IMessage *im = [[IMessage alloc] init];
    NSDictionary *extraDic = @{
        @"version"       : @3,
        @"platform"      : [self getPlatForm],
        @"type"          : @"videoChat",
        @"content"       : [contentDic mj_JSONString],
        @"sound"         : @"video_chat_alert.caf",
        @"ios_push_tips" : [NSString stringWithFormat:@"n_staff_%@|%@", USER, @"staff_staff"]
    };
    NSString *userName = [CHGBSignatureModel localSignatureModel].nickname;
    NSString *placeString = [NSString stringWithFormat:@"%@邀请你进行%@", userName, self.chatType == WebRTCChatTypeVideo ? @"视频聊天" : @"语音聊天"];
    [self configureMessageBodyWith:im extraDic:extraDic placeStr:placeString];
    [self sendPeerMessage:im];
    [self startResponseTimer];
    if (chatType == WebRTCChatTypeVideo) {
        [CHGBVideoChatAlertTool startLoopPlayVideoChatAlert];
    } else {
        [CHGBVideoChatAlertTool startLoopPlayVideoChatEarPhone];
    }
}

- (void)sendVideoChatEndMessageWithChatType:(WebRTCChatType)chatType
                                    Content:(NSString *)content
                          SendCompleteBlock:(sendVideoChatMessageCompleteBlock)sendCompleteBlock{
    
    if (content == nil) {
        NSLog(@"Can't send empty message");
    }
    
    NSDictionary *contentDic = @{
        @"type": chatType == WebRTCChatTypeVideo ? @1 : @2,
        @"content": content
    };
    
    IMessage *im = [[IMessage alloc] init];
    NSDictionary *extraDic = @{
        @"version"       : @3,
        @"platform"      : [self getPlatForm],
        @"type"          : @"videoChat",
        @"content"       : [contentDic mj_JSONString],
        @"ios_push_tips" : [NSString stringWithFormat:@"n_staff_%@|%@", USER, @"staff_staff"]
    };
    [self configureMessageBodyWith:im extraDic:extraDic placeStr:self.chatType == WebRTCChatTypeVideo ? @"[视频通话]" : @"[语音通话]"];
    [self saveMessage:im];
    if (self.refreshDelegate != nil && [self.refreshDelegate respondsToSelector:@selector(newMessageSend:)]) {
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf.refreshDelegate newMessageSend:im];
        });
    }
    if (sendCompleteBlock != nil) {
        sendCompleteBlock(im);
    }
}

- (void)sendVideoChatBusyMessageWithSourceID:(NSString *)sourceID
                                    TargetID:(NSString *)targetID
                                    ChatType:(WebRTCChatType)chatType {
    
    [CHGBVideoChatTool sharedInstance].sourceUID = sourceID;
    [CHGBVideoChatTool sharedInstance].targetUID = targetID;
    [CHGBVideoChatTool sharedInstance].chatType = chatType;
    [[CHGBVideoChatTool sharedInstance] initProperty];
    [[CHGBVideoChatTool sharedInstance] stopResponseTimer];
    
    NSDictionary *contentDic = @{
        @"type": chatType == WebRTCChatTypeVideo ? @1 : @2,
        @"content": @"对方忙线中"
    };
    
    IMessage *im = [[IMessage alloc] init];
    NSDictionary *extraDic = @{
        @"version"       : @3,
        @"platform"      : [self getPlatForm],
        @"type"          : @"videoChat",
        @"content"       : [contentDic mj_JSONString],
        @"ios_push_tips" : [NSString stringWithFormat:@"n_staff_%@|%@", USER, @"staff_staff"]
    };
    [self configureMessageBodyWith:im extraDic:extraDic placeStr:self.chatType == WebRTCChatTypeVideo ? @"视频聊天消息" : @"音频聊天消息"];
    [self saveMessage:im];
    [self sendPeerMessage:im];
    if ([[CHGBVideoChatTool sharedInstance].delegate respondsToSelector:@selector(needCloseViewWithMessage:)]) {
        [[CHGBVideoChatTool sharedInstance].delegate needCloseViewWithMessage:@"对方忙线中"];
    }
}

- (void)sendRTOfferWithOfferSDP:(NSString *)offerSDP {
    if (offerSDP == nil || [offerSDP isEqualToString:@""]) {
        NSLog(@"offerSDP is empty");
        return;
    }
    
    NSDictionary *contentDic = @{
        @"signaling": offerSDP
    };
    
    NSDictionary *argsDic = @{
        @"type": _sharedInstance.chatType == WebRTCChatTypeVideo ? @1 : @2,
        @"cmd": @"offer",
        @"content": contentDic,
    };
    
    NSDictionary *messageDic = @{
        @"cmd": @"videochat",
        @"args": argsDic
    };
    
    [self sendRTMessageWithDic:messageDic];
}

- (void)sendRTCandidateWithCandidateDictionary:(NSDictionary *)dictionary {
    if (dictionary == nil || dictionary.count == 0) {
        NSLog(@"candiateJSON is empty");
        return;
    }
    
    NSDictionary *argsDic = @{
        @"type": _sharedInstance.chatType == WebRTCChatTypeVideo ? @1 : @2,
        @"cmd": @"candidate",
        @"content": dictionary,
    };
    
    NSDictionary *messageDic = @{
        @"cmd": @"videochat",
        @"args": argsDic
    };
    
    [self sendRTMessageWithDic:messageDic];
}

- (void)sendRTAnswerWithAnswerSDP:(NSString *)answerSDP {
    if (answerSDP == nil || [answerSDP isEqualToString:@""]) {
        NSLog(@"offerSDP is empty");
        return;
    }
    
    NSDictionary *contentDic = @{
        @"signaling": answerSDP
    };
    
    NSDictionary *argsDic = @{
        @"type": _sharedInstance.chatType == WebRTCChatTypeVideo ? @1 : @2,
        @"cmd": @"answer",
        @"content": contentDic,
    };
    
    NSDictionary *messageDic = @{
        @"cmd": @"videochat",
        @"args": argsDic
    };
    
    [self sendRTMessageWithDic:messageDic];
}

- (void)sendRTSwitchToAudio {
    NSDictionary *contentDic = @{ @"type": _sharedInstance.chatType == WebRTCChatTypeVideo ? @1 : @2 };
    
    NSDictionary *argsDic = @{
        @"type": _sharedInstance.chatType == WebRTCChatTypeVideo ? @1 : @2,
        @"cmd": @"switchToAudio",
        @"content": contentDic,
    };
    
    NSDictionary *messageDic = @{
        @"cmd": @"videochat",
        @"args": argsDic
    };
    
    [self sendRTMessageWithDic:messageDic];
}

- (void)sendRTPickupWithType:(WebRTCChatType)type {
    NSDictionary *contentDic = @{ @"type": type == WebRTCChatTypeVideo ? @1 : @2 };
    
    NSDictionary *argsDic = @{
        @"type": _sharedInstance.chatType == WebRTCChatTypeVideo ? @1 : @2,
        @"cmd": @"pickup",
        @"content": contentDic,
    };
    
    NSDictionary *messageDic = @{
        @"cmd": @"videochat",
        @"args": argsDic
    };
    [self stopResponseTimer];
    [self sendRTMessageWithDic:messageDic];
}

- (void)sendRTBusy {
    NSDictionary *contentDic = @{ @"type": _sharedInstance.chatType == WebRTCChatTypeVideo ? @1 : @2 };
    
    NSDictionary *argsDic = @{
        @"type": _sharedInstance.chatType == WebRTCChatTypeVideo ? @1 : @2,
        @"cmd": @"busy",
        @"content": contentDic,
    };
    
    NSDictionary *messageDic = @{
        @"cmd": @"videochat",
        @"args": argsDic
    };
    
    [self sendRTMessageWithDic:messageDic];
}

- (void)sendRTBusyWithSourceID:(NSString *)sourceID TargetID:(NSString *)targetID ChatType:(WebRTCChatType)chatType {
    NSDictionary *contentDic = @{ @"type": chatType == WebRTCChatTypeVideo ? @1 : @2 };
    
    NSDictionary *argsDic = @{
        @"type": chatType == WebRTCChatTypeVideo ? @1 : @2,
        @"cmd": @"busy",
        @"content": contentDic,
    };
    
    NSDictionary *messageDic = @{
        @"cmd": @"videochat",
        @"args": argsDic
    };
        
    RTMessage *rtm = [[RTMessage alloc] init];
    [rtm setSender:targetID.longLongValue];
    [rtm setReceiver:sourceID.longLongValue];
    [rtm setContent:messageDic.mj_JSONString];
    [[IMService instance] sendRTMessage:rtm];
    NSLog(@"send RTMessage sender is %@ and receiver is %@ and message is %@", targetID, sourceID, rtm.content);
}

- (void)sendRTCancel {
    NSDictionary *contentDic = @{ @"type": _sharedInstance.chatType == WebRTCChatTypeVideo ? @1 : @2 };
    
    NSDictionary *argsDic = @{
        @"type": _sharedInstance.chatType == WebRTCChatTypeVideo ? @1 : @2,
        @"cmd": @"cancel",
        @"content": contentDic,
    };
    
    NSDictionary *messageDic = @{
        @"cmd": @"videochat",
        @"args": argsDic
    };
    
    [self sendRTMessageWithDic:messageDic];
}

- (void)sendRTReject {
    NSDictionary *contentDic = @{ @"type": _sharedInstance.chatType == WebRTCChatTypeVideo ? @1 : @2 };
    
    NSDictionary *argsDic = @{
        @"type": _sharedInstance.chatType == WebRTCChatTypeVideo ? @1 : @2,
        @"cmd": @"reject",
        @"content": contentDic,
    };
    
    NSDictionary *messageDic = @{
        @"cmd": @"videochat",
        @"args": argsDic
    };
    
    [self sendRTMessageWithDic:messageDic];
}

- (void)sendRTHangup {
    NSDictionary *contentDic = @{ @"type": _sharedInstance.chatType == WebRTCChatTypeVideo ? @1 : @2 };
    
    NSDictionary *argsDic = @{
        @"type": _sharedInstance.chatType == WebRTCChatTypeVideo ? @1 : @2,
        @"cmd": @"hangup",
        @"content": contentDic,
    };
    
    NSDictionary *messageDic = @{
        @"cmd": @"videochat",
        @"args": argsDic
    };
    
    [self sendRTMessageWithDic:messageDic];
}

- (void)sendRTNoResponse {
    NSDictionary *contentDic = @{ @"type": _sharedInstance.chatType == WebRTCChatTypeVideo ? @1 : @2 };
    
    NSDictionary *argsDic = @{
        @"type": _sharedInstance.chatType == WebRTCChatTypeVideo ? @1 : @2,
        @"cmd": @"noresponse",
        @"content": contentDic,
    };
    
    NSDictionary *messageDic = @{
        @"cmd": @"videochat",
        @"args": argsDic
    };
    
    [self sendRTMessageWithDic:messageDic];
}

#pragma mark - Timer

/// 1s一次发送心跳
- (void)startHeartBeatTimer {
    __weak typeof(self) weakSelf = self;
    [[CHGCDTimerManager sharedInstance] scheduledGCDTimerWithName:_heartBeatTimerName interval:1.0 queue:nil repeats:YES action:^{
        [weakSelf sendHeartBeat];
    }];
}

- (void)stopHeartBeatTimer {
    [[CHGCDTimerManager sharedInstance] cancelTimerWithName:_heartBeatTimerName];
}

/// 心跳超时，断开连接的计时，心跳超时后发送连接失败的消息，关闭页面
- (void)startDisconnectTimer {
    __weak typeof(self) weakSelf = self;
    _disconnectCount = 0;
    [[CHGCDTimerManager sharedInstance] scheduledGCDTimerWithName:_disconnectTimerName interval:1.0 queue:nil repeats:YES action:^{
        if (self.disconnectCount >= self.disconnectTime) {
            [weakSelf stopDisconnectTimer];
            [weakSelf stopHeartBeatTimer];
            dispatch_async(dispatch_get_main_queue(), ^{
                [weakSelf reportVideoChatStatusWithStatus:0];
                [weakSelf sendChatDisconnected];
            });
            return;
        }
        
        self.disconnectCount++;
    }];
}

- (void)stopDisconnectTimer {
    _disconnectCount = 0;
    [[CHGCDTimerManager sharedInstance] cancelTimerWithName:_disconnectTimerName];
}

- (void)startChatTimer {
    __weak typeof(self) weakSelf = self;
    _chatTimeCount = 1;
    _chatTimeString = @"00:01";
    [[CHGCDTimerManager sharedInstance] scheduledGCDTimerWithName:_chatTimerName interval:1.0 queue:dispatch_get_global_queue(0, 0) repeats:YES action:^{
        weakSelf.chatTimeCount++;
        [weakSelf calculateChatTimeString];
    }];
}

- (void)calculateChatTimeString {
    NSInteger hours = 0;
    NSInteger minutes = 0;
    NSInteger seconds = 0;
    NSString *minutesStr;
    NSString *secondsStr;
    
    hours = self.chatTimeCount / 3600;
    if (hours > 0) {
        minutes = (self.chatTimeCount - 3600 * hours) / 60;
        if (minutes > 0) {
            seconds = (self.chatTimeCount - 3600 * hours) - (60 * minutes);
        } else {
            seconds = (self.chatTimeCount - 3600 * hours);
        }
    } else {
        minutes = self.chatTimeCount / 60;
        if (minutes > 0) {
            seconds = (self.chatTimeCount - 60 * minutes);
        } else {
            seconds = self.chatTimeCount;
        }
    }
    
    if (minutes < 10) {
        minutesStr = [NSString stringWithFormat:@"0%ld", minutes];
    } else {
        minutesStr = [NSString stringWithFormat:@"%ld", minutes];
    }
    
    if (seconds < 10) {
        secondsStr = [NSString stringWithFormat:@"0%ld", seconds];
    } else {
        secondsStr = [NSString stringWithFormat:@"%ld", seconds];
    }
    
    if (hours > 0) {
        self.chatTimeString = [NSString stringWithFormat:@"%ld:%@:%@", hours, minutesStr, secondsStr];
    } else {
        self.chatTimeString = [NSString stringWithFormat:@"%@:%@", minutesStr, secondsStr];
    }
}

- (void)stopChatTimer {
    _chatTimeCount = 1;
    _chatTimeString = @"00:01";
    [[CHGCDTimerManager sharedInstance] cancelTimerWithName:_chatTimerName];
}

/**
 * 接听方和发起方的接听和响应计时方法
 * 接听方在工具类实例初始化时开始计时，发起方在发送通话邀请后开始计时
 * 发起方发起邀请30s后40s时，提示对方手机不在身边
 * 发起方超过60s后发送无应答的通话结束消息，发送完成后发送无应答的消息，上报通话状态，提示对方无应答并关闭页面
 * 接听方超过60s后提示对方无应答并关闭页面
 */
- (void)startResponseTimer {
    _responseCount = 1;
    __weak typeof(self) weakSelf = self;
    [[CHGCDTimerManager sharedInstance] scheduledGCDTimerWithName:_responseTimerName interval:1.0 queue:dispatch_get_global_queue(0, 0) repeats:YES action:^{
        weakSelf.responseCount++;
        if (weakSelf.responseCount == self.responseTime / 2 || weakSelf.responseCount == self.responseTime / 2 + 10) {
            if (weakSelf.isSource) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    if ([weakSelf.delegate respondsToSelector:@selector(toastAlertWithMessage:)]) {
                        [weakSelf.delegate toastAlertWithMessage:@"对方手机可能不在身边，建议稍后再试"];
                    }
                });
            }
        }
        
        if (self.responseCount >= self.responseTime) {
            [weakSelf stopResponseTimer];
            if (weakSelf.isSource) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    [weakSelf sendVideoChatEndMessageWithChatType:self.chatType Content:@"对方无应答" SendCompleteBlock:^(IMessage * _Nonnull message) {
                        [weakSelf sendPeerMessage:message];
                        if ([weakSelf.delegate respondsToSelector:@selector(needCloseViewWithMessage:)]) {
                            [weakSelf sendRTNoResponse];
                            [weakSelf reportVideoChatStatusWithStatus:0];
                            [weakSelf.delegate needCloseViewWithMessage:@"对方无应答"];
                        }
                    }];
                });
                
            } else {
                dispatch_async(dispatch_get_main_queue(), ^{
                    if ([weakSelf.delegate respondsToSelector:@selector(needCloseViewWithMessage:)]) {
                        [weakSelf reportVideoChatStatusWithStatus:0];
                        [weakSelf.delegate needCloseViewWithMessage:@"对方无应答"];
                    }
                });
            }
        }
    }];
}

- (void)stopResponseTimer {
    _responseCount = 1;
    [[CHGCDTimerManager sharedInstance] cancelTimerWithName:_responseTimerName];
}

- (void)startReportTimer {
    __weak typeof(self) weakSelf = self;
    [[CHGCDTimerManager sharedInstance] scheduledGCDTimerWithName:_reportTimerName interval:60 queue:dispatch_get_global_queue(0, 0) repeats:YES action:^{
        [weakSelf reportVideoChatStatusWithStatus:1];
    }];
}

- (void)stopReportTimer {
    [[CHGCDTimerManager sharedInstance] cancelTimerWithName:_reportTimerName];
}


/// 重连的定时器方法，2s一次开始发送Offer
- (void)startReconnectTimer {
    __weak typeof(self) weakSelf = self;
    [[CHGCDTimerManager sharedInstance] scheduledGCDTimerWithName:_reconnectTimerName interval:2 queue:dispatch_get_global_queue(0, 0) repeats:YES action:^{
        weakSelf.reconnectCount++;
        if (weakSelf.reconnectCount >= weakSelf.reconnectTime) {
            [weakSelf stopReconnectTimer];
        }
        [weakSelf sendOffer];
    }];
}

- (void)stopReconnectTimer {
    _reconnectCount = 1;
    _needReconnect = NO;
    [[CHGCDTimerManager sharedInstance] cancelTimerWithName:_reconnectTimerName];
}

#pragma mark - Request

- (void)reportVideoChatStatusWithStatus:(NSInteger)status{
    NSInteger type = _realChatType == WebRTCChatTypeVideo ? 1 : 2;
    NSString *senderDeviceID, *receiverDeviceID;
    if (_isSource) {
        senderDeviceID = APPIDENTIFIER;
    } else {
        receiverDeviceID = APPIDENTIFIER;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        [GBIMNetManager postReportVideoChatStatusWithSenderID:self->_sourceUID ReceiverID:self->_targetUID SenderDeviceID:senderDeviceID ReceiverDeviceID:receiverDeviceID Status:status Type:type onSucc:^(NSData * _Nonnull data) {
            NSDictionary *jsonDic = [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingMutableLeaves error:nil];
            NSString *codeStr = [NSString stringWithFormat:@"%@", jsonDic[@"code"]];
            if (jsonDic[@"code"] && [codeStr integerValue] != 0) {
                NSLog(@"上报视频聊天状态失败, code == %@", codeStr);
                return;
            }
            
            NSString *dataStr = [NSString stringWithFormat:@"%@", jsonDic[@"data"]];
            NSLog(@"上报视频聊天状态%ld : %@", status, dataStr);
        } onFail:^(NSError * _Nonnull error) {
            NSLog(@"视频聊天状态上报失败，%@", error.localizedDescription);
        }];
    });
}

#pragma mark - RTCPeerConnectionDelegate

- (void)peerConnection:(nonnull RTCPeerConnection *)peerConnection didAddStream:(nonnull RTCMediaStream *)stream {
    NSLog(@"peerConnection didAddStream %@", [stream description]);
}

/**
 * WebRTC ICE连接状态改变的回调方法
 * 如果状态时已连接，需要时第一次初始化，连接激活的状态下去触发UI更新为已连接的状态，设置远程视频流的渲染，同时通知视图当前连接状态为已连接，并提示已接通，开始通话计时
 * 如果状态为断开连接和连接失败，则发起方开始重连
 */
- (void)peerConnection:(nonnull RTCPeerConnection *)peerConnection didChangeIceConnectionState:(RTCIceConnectionState)newState {
    NSLog(@"peerConnection didChangeIceConnectionState %ld",(long)newState);
    if (newState == RTCIceConnectionStateConnected) {
        _connectEndTime = NSDate.date.timeIntervalSince1970;
        NSLog(@"connection time is %f", _connectEndTime - _connectStartTime);
        self.status = WebRTCVideoChatStatusConnected;
        if (_needUpdateUI && _connectionActivated) {
            _needUpdateUI = NO;
            __weak typeof(self) weakSelf = self;
            dispatch_async(dispatch_get_main_queue(), ^{
                [weakSelf.remoteVideoTrack addRenderer:self.remoteVideoView];
            });
            if (_delegate && [_delegate respondsToSelector:@selector(WebRTCStatusChanged:)]) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    [weakSelf.delegate WebRTCStatusChanged:weakSelf.status];
                });
            }
            if (_delegate && [_delegate respondsToSelector:@selector(updateUIToConnectedStatus)]) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    [weakSelf.delegate updateUIToConnectedStatus];
                });
            }
            if (_delegate && [_delegate respondsToSelector:@selector(toastAlertWithMessage:)]) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    [weakSelf.delegate toastAlertWithMessage:@"已接通"];
                });
            }
            [self startChatTimer];
        }
        [self stopReconnectTimer];
    } else if (newState == RTCIceConnectionStateDisconnected) {
        __weak typeof(self) weakSelf = self;
        if (!_isClosing) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [weakSelf.delegate alertWithMessage:@"当前网络环境不佳，已经断开连接"];
            });
        }
        _needReconnect = YES;
        if (_isSource) {
            [self webRTCReconnect];
        }
    } else if (newState == RTCIceConnectionStateFailed) {
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf.delegate alertWithMessage:@"连接失败"];
        });
        _needReconnect = YES;
        if (_isSource) {
            [self webRTCReconnect];
        }
    }
}

- (void)peerConnection:(nonnull RTCPeerConnection *)peerConnection didChangeIceGatheringState:(RTCIceGatheringState)newState {
    NSLog(@"peerConnection didChangeIceGatheringState %ld", (long)newState);
}

- (void)peerConnection:(nonnull RTCPeerConnection *)peerConnection didChangeSignalingState:(RTCSignalingState)stateChanged {
    NSLog(@"peerConnection didChangeSignalingState %ld", (long)stateChanged);
}

- (void)peerConnection:(nonnull RTCPeerConnection *)peerConnection didGenerateIceCandidate:(nonnull RTCIceCandidate *)candidate {
    dispatch_async(dispatch_get_main_queue(), ^{
        NSDictionary *candidateDic = @{
            @"sdp" : candidate.sdp,
            @"sdpMid" : candidate.sdpMid,
            @"sdpMLineIndex" : [NSString stringWithFormat:@"%d",candidate.sdpMLineIndex]
        };
        [[CHGBVideoChatTool sharedInstance] sendRTCandidateWithCandidateDictionary:candidateDic];
    });
}

/**
 * WebRTC 远程流添加了接收器的回调方法
 * 因为使用了semantics为unifiedplan，会出现多个视频轨道
 * 在设置远程视频轨道的时候需要执行以下判断，必须是可用，必须是Live，使用第一个轨道的情况才能正确进行远程视频渲染
 */
- (void)peerConnection:(RTCPeerConnection *)peerConnection didAddReceiver:(RTCRtpReceiver *)rtpReceiver streams:(NSArray<RTCMediaStream *> *)mediaStreams {
    NSLog(@"peerConnection didAddReceiver");
    RTCMediaStreamTrack* track = rtpReceiver.track;
    if([track.kind isEqualToString:kRTCMediaStreamTrackKindVideo]){
        RTCVideoTrack *videoTrack = (RTCVideoTrack*)track;
        if (!videoTrack.isEnabled || videoTrack.readyState != RTCMediaStreamTrackStateLive || _remoteVideoTrack != nil) {
            return;
        }
        _remoteVideoTrack = videoTrack;
        NSLog(@"remoteVideoTrack is %@", _remoteVideoTrack.source);
    } else if ([track.kind isEqualToString:kRTCMediaStreamTrackKindAudio]) {
        NSLog(@"track is audio");
    }
    if (_isSpeaker) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (ino64_t)(2 * NSEC_PER_SEC)), dispatch_get_global_queue(0, 0), ^{
            [self switchSpeakerOn];
        });
    } else {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (ino64_t)(2 * NSEC_PER_SEC)), dispatch_get_global_queue(0, 0), ^{
            [self switchSpeakerOff];
        });
    }
}

/**
 * WebRTC的DataChannel已经打开了的回调方法
 * 开始心跳计时，开始心跳超时计时，关闭重连计时器
 */
- (void)peerConnection:(nonnull RTCPeerConnection *)peerConnection didOpenDataChannel:(nonnull RTCDataChannel *)dataChannel {
    _remoteChannel = dataChannel;
    [self startHeartBeatTimer];
    [self startDisconnectTimer];
    [self stopReconnectTimer];
    NSLog(@"peerConnection didOpenDataChannel %@", [dataChannel description]);
}

- (void)peerConnection:(nonnull RTCPeerConnection *)peerConnection didRemoveIceCandidates:(nonnull NSArray<RTCIceCandidate *> *)candidates {
    NSLog(@"peerConnection didRemoveIceCandidates %@", [candidates description]);
}

- (void)peerConnection:(nonnull RTCPeerConnection *)peerConnection didRemoveStream:(nonnull RTCMediaStream *)stream {
    NSLog(@"peerConnection didRemoveStream %@", [stream description]);
}

- (void)peerConnectionShouldNegotiate:(nonnull RTCPeerConnection *)peerConnection {
    NSLog(@"peerConnectionShouldNegotiate");
}

#pragma mark - RTCDataChannelDelegate

- (void)dataChannel:(nonnull RTCDataChannel *)dataChannel didReceiveMessageWithBuffer:(nonnull RTCDataBuffer *)buffer {
    NSString *bufferString = [[NSString alloc] initWithData:buffer.data encoding:NSUTF8StringEncoding];
    NSDictionary *dictionary = [bufferString mj_JSONObject];
    if (dictionary[@"cmd"] == nil) {
        return;
    }
    
    NSString *cmd = dictionary[@"cmd"];
    if ([cmd isEqualToString:self.heartBeatTimerName]) {
        [self startDisconnectTimer];
        NSLog(@"received heartBeat");
    }
}

- (void)dataChannelDidChangeState:(nonnull RTCDataChannel *)dataChannel {
    NSLog(@"dataChannelDidChangeState");
}

#pragma mark - PeerMessageObserver

- (void)onPeerMessage:(IMMessage *)msg {
    if (msg.sender != [self.targetUID longLongValue] && msg.receiver != [self.targetUID longLongValue]) {
        NSLog(@"消息目标不对");
        return;
    }
    
    NSLog(@"receive msg:%@",msg);
    IMessage *m = [[IMessage alloc] init];
    m.sender = msg.sender;
    m.receiver = msg.receiver;
    m.secret = NO;
    m.msgLocalID = msg.msgLocalID;
    m.rawContent = msg.content;
    m.timestamp = msg.timestamp;
    m.isOutgoing = (msg.sender == self.currentUID);
    if (msg.sender == self.currentUID) {
        m.flags = m.flags | MESSAGE_FLAG_ACK;
    }
    
    GBServiceMessageModel *model = [[GBServiceMessageModel alloc] init];
    if (m.rawContent) {
        NSData *jsonData = [m.rawContent dataUsingEncoding:NSUTF8StringEncoding];
        NSDictionary *dic = [NSJSONSerialization JSONObjectWithData:jsonData options:NSJSONReadingMutableLeaves error:nil];
        model = [GBServiceMessageModel mj_objectWithKeyValues:dic];
    }
    if (model == nil) {
        NSLog(@"model is nil");
    }
    
    NSString *typeString = model.msg_body.extras.type;
    if (![typeString isEqualToString:@"videoChat"] && ![typeString isEqualToString:@"audioChat"]) {
        NSLog(@"It's not video chat message");
        return;
    }
    
    if (m.haveRead) {
        NSLog(@"message have read");
        return;
    }
}

- (void)onPeerMessageFailure:(IMMessage *)msg {
    NSLog(@"onPeerMessageFailure msg is %@", [msg description]);
}


#pragma mark - RTMessageObserver

- (void)onRTMessage:(RTMessage *)rt{
    if (rt == nil || ![rt.content hasContent]) {
        return;
    }
    
    int64_t senderID = 0;
    if (_isSource) {
        senderID = self.targetUID.longLongValue;
    } else {
        senderID = self.sourceUID.longLongValue;
    }
    if (rt.receiver != _currentUID || rt.sender != senderID) {
        return;
    }
    
    NSData *jsonData = [rt.content dataUsingEncoding:NSUTF8StringEncoding];
    NSDictionary *dic = [NSJSONSerialization JSONObjectWithData:jsonData options:NSJSONReadingMutableContainers error:nil];
    NSLog(@"received RT Message %@", dic);
    NSString *cmd = (NSString*)dic[@"cmd"];
    NSDictionary *args = (NSDictionary *)[dic[@"args"] mj_JSONObject];
    
    if (![cmd isEqualToString:@"videochat"]) {
        NSLog(@"It's not video chat message");
        return;
    }
    
    if (args == nil || args.count == 0) {
        NSLog(@"It's not validate message");
        return;
    }
    
    NSString *chatCmd = args[@"cmd"];
    NSDictionary *contentDic = (NSDictionary *)[args[@"content"] mj_JSONObject];
    if (chatCmd == nil || [chatCmd isEqualToString:@""]) {
        NSLog(@"It's not validate chat cmd");
        return;
    }
    
    if (contentDic == nil) {
        NSLog(@"It's not validate chat message");
        return;
    }
    
    /**
     * 发起方收到接听的消息后
     * 判断接听的类型，如果是视频接听，则发送Offer，设置连接激活标志位为YES，状态更新为邀请已接受，同时通知UI状态改变并提示
     * 如果是音频接听，则发送Offer，设置连接激活标志位为YES，状态更新为邀请已接受，如果之前是视频通话，还需要通知UI改变为音频通话的状态，并进行提示
     * 最后停止播放提示音，播放接听提示音
     */
    if ([chatCmd isEqualToString:@"pickup"]) {
        [self stopResponseTimer];
        NSInteger type = [contentDic[@"type"] longValue];
        if (type == 1) { // video
            [self sendOffer];
            _connectionActivated = YES;
            _status = WebRTCVideoChatStatusInviteAccepted;
            if ([_delegate respondsToSelector:@selector(WebRTCStatusChanged:)]) {
                [_delegate WebRTCStatusChanged:_status];
            }
            if ([_delegate respondsToSelector:@selector(steadyToastAlertWithMessage:)]) {
                __weak typeof(self) weakSelf = self;
                dispatch_async(dispatch_get_main_queue(), ^{
                    [weakSelf.delegate steadyToastAlertWithMessage:@"连接中"];
                });
            }
        } else if (type == 2) { // audio
            [self sendOffer];
            _connectionActivated = YES;
            _status = WebRTCVideoChatStatusInviteAccepted;
            if ([_delegate respondsToSelector:@selector(WebRTCStatusChanged:)]) {
                [_delegate WebRTCStatusChanged:_status];
            }
            // _chatType = WebRTCChatTypeAudio; after not change
            // 手动开启扬声器的不修改设置
            if (_chatType == WebRTCChatTypeVideo) {
                if ([self.delegate respondsToSelector:@selector(chatTypeSwitchedToAudio)]) {
                    [self.delegate chatTypeSwitchedToAudio];
                }
                _isSpeaker = NO; // 切到语音通话需要使用听筒播放音频
                _realChatType = WebRTCChatTypeAudio;
                [self reportVideoChatStatusWithStatus:1];
                dispatch_async(dispatch_get_main_queue(), ^{
                    if ([self.delegate respondsToSelector:@selector(switchVideoUIToAudioUI)]) {
                        [self.delegate switchVideoUIToAudioUI];
                    }
                    if ([self.delegate respondsToSelector:@selector(toastAlertWithMessage:)]) {
                        [self.delegate toastAlertWithMessage:@"对方已切到语音通话，请使用听筒接听"];
                    }
                });
            }
        }
        [CHGBVideoChatAlertTool stopPlay];
        [[CHAudioPlayer sharedInstance] playHangUp];
    } else if ([chatCmd isEqualToString:@"switchToAudio"]) {
        /**
         * 如果是切换到音频的消息，设置扬声器标志为NO，关闭扬声器
         * 改变通话类型为音频，同时上报通话状态，通话状态中携带了当前的通话类型，在接听方获取有效发起方时会接收到是音频通话的邀请
         * 通知UI改变为音频通话状态，停止视频采集和预览
         */
        _isSpeaker = NO;
        dispatch_async(dispatch_get_main_queue(), ^{
            [self switchSpeakerOff];
        });
        if ([self.delegate respondsToSelector:@selector(chatTypeSwitchedToAudio)]) {
            [self.delegate chatTypeSwitchedToAudio];
        }
        _realChatType = WebRTCChatTypeAudio;
        [self reportVideoChatStatusWithStatus:1];
        dispatch_async(dispatch_get_main_queue(), ^{
            if ([self.delegate respondsToSelector:@selector(switchVideoUIToAudioUI)]) {
                [self.delegate switchVideoUIToAudioUI];
            }
            if ([self.delegate respondsToSelector:@selector(toastAlertWithMessage:)]) {
                [self.delegate toastAlertWithMessage:@"对方已切到语音通话，请使用听筒接听"];
            }
        });
        [_videoCapturer stopCapture];
    } else if ([chatCmd isEqualToString:@"offer"]) {
        // 必须是接听方，并且已经点击了接听按钮接收到的Offer才有效
        if (_isSource || !_isPickedUp) {
            return;
        }
        
        NSString *signaling = contentDic[@"signaling"];
        if (signaling != nil) {
            NSString *sdpstr = [self base64DecodeString:signaling];
            //NSLog(@"receive offer sdp is %@", sdpstr);
            RTCSessionDescription *sdp = [[RTCSessionDescription alloc]initWithType:RTCSdpTypeOffer sdp:sdpstr];
            __weak typeof(self) weakSelf = self;
            [_connection setRemoteDescription:sdp completionHandler:^(NSError * _Nullable error) {
                //NSLog(@"offer sdp is %@",sdp);
                [weakSelf sendAnswer];
            }];
        }
        // 接听方收到Offer之后设置连接激活标志为YES，WebRTC连接成功后才会更新UI
        _connectionActivated = YES;
    } else if ([chatCmd isEqualToString:@"candidate"]) {
        if (_isTarget && !_isPickedUp) {
            return;
        }
        RTCIceCandidate *Candidate = [[RTCIceCandidate alloc] initWithSdp:contentDic[@"sdp"] sdpMLineIndex:[contentDic[@"sdpMLineIndex"] intValue] sdpMid:contentDic[@"sdpMid"]];
        
        [_connection addIceCandidate:Candidate];
    } else if ([chatCmd isEqualToString:@"answer"]) {
        NSString *signaling = contentDic[@"signaling"];
        [self stopReconnectTimer];
        if (signaling != nil) {
            NSString *sdpstr = [self base64DecodeString:signaling];
            //NSLog(@"receive answer sdp is %@", sdpstr);
            RTCSessionDescription *sdp = [[RTCSessionDescription alloc]initWithType:RTCSdpTypeAnswer sdp:sdpstr];
            [_connection setRemoteDescription:sdp completionHandler:^(NSError * _Nullable error) {
                //NSLog(@"answer sdp is %@",sdp);
            }];
        }
    } else if ([chatCmd isEqualToString:@"cancel"]) {
        /**
         * 接听方收到取消信息后，将关闭标志设置为YES
         * 停止通话状态上报计时器，上报通话状态为空闲
         * 提示对方已挂断
         * 停止播放提示声音，播放挂断提示音
         */
        if (_isClosing) {
            return;
        }
        
        _isClosing = YES;
        [self stopReportTimer];
        [self reportVideoChatStatusWithStatus:0];
//        if (_isSource) {
//            [[CHGBVideoChatTool sharedInstance] sendVideoChatEndMessageWithChatType:_chatType Content:@"已取消" SendCompleteBlock:^(IMessage * _Nonnull message) {
//                [self sendPeerMessage:message];
//            }];
//        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if ([self.delegate respondsToSelector:@selector(needCloseViewWithMessage:)]) {
                //[self.delegate needCloseView];
                [self.delegate needCloseViewWithMessage:@"对方已挂断，通话结束"];
            }
        });
        [CHGBVideoChatAlertTool stopPlay];
        [[CHAudioPlayer sharedInstance] playHangUp];
    } else if ([chatCmd isEqualToString:@"reject"]) {
        /**
         * 通话发起方接收到拒绝消息后
         * 设置正在关闭标志为YES
         * 停止通话状态上报计时器，上报通话状态为空闲
         * 发送已拒绝的通话结束消息
         * 提示并关闭页面，停止播放提示音，播放挂断提示音
         */
        if (_isClosing) {
            return;
        }
        
        _isClosing = YES;
        [self stopReportTimer];
        [self reportVideoChatStatusWithStatus:0];
        if (_isSource) {
            [[CHGBVideoChatTool sharedInstance] sendVideoChatEndMessageWithChatType:_chatType Content:@"已拒绝" SendCompleteBlock:^(IMessage * _Nonnull message) {
                [self sendPeerMessage:message];
            }];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if ([self.delegate respondsToSelector:@selector(needCloseViewWithMessage:)]) {
                //[self.delegate needCloseView];
                NSString *alertString = [NSString stringWithFormat:@"对方拒绝了你的%@通话请求", self.realChatType == WebRTCChatTypeVideo ? @"视频" : @"语音"];
                [self.delegate needCloseViewWithMessage:alertString];
            }
        });
        [CHGBVideoChatAlertTool stopPlay];
        [[CHAudioPlayer sharedInstance] playHangUp];
    } else if ([chatCmd isEqualToString:@"hangup"]) {
        /**
         * 通话双方接收到挂断消息后
         * 停止通话状态上报计时器，上报通话状态为空闲
         * 如果是接听方标记下一次通话结束信息为已读
         * 如果是发起方发送通话时间的结束消息
         * 提示对方已挂断并关闭页面
         * 停止播放提示音并播放挂断提示音
         */
        if (_isClosing) {
            return;
        }
        
        [self stopReportTimer];
        [self reportVideoChatStatusWithStatus:0];
        _isClosing = YES;
        if (_isTarget) {
            [CHGBVideoChatMsgTool setNextTimeWontAdd:YES];
        } else {
            NSString *endString = [NSString stringWithFormat:@"通话时长%@",_chatTimeString];
            [[CHGBVideoChatTool sharedInstance] sendVideoChatEndMessageWithChatType:_chatType Content:endString SendCompleteBlock:^(IMessage * _Nonnull message) {
                [self sendPeerMessage:message];
            }];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if ([self.delegate respondsToSelector:@selector(needCloseViewWithMessage:)]) {
                [self.delegate needCloseViewWithMessage:@"对方已挂断，通话结束"];
            }
        });
        [CHGBVideoChatAlertTool stopPlay];
        [[CHAudioPlayer sharedInstance] playHangUp];
    } else if ([chatCmd isEqualToString:@"noresponse"]) {
        /**
         * 接听方接收到未接听的消息后
         * 停止通话状态上报计时器，上报通话状态为空闲
         * 提示对方挂断并关闭页面
         * 提示播放提示音，播放挂断提示音
         */
        [self stopReportTimer];
        [self reportVideoChatStatusWithStatus:0];
        dispatch_async(dispatch_get_main_queue(), ^{
            if ([self.delegate respondsToSelector:@selector(needCloseViewWithMessage:)]) {
                [self.delegate needCloseViewWithMessage:@"对方已挂断，通话结束"];
            }
        });
        [CHGBVideoChatAlertTool stopPlay];
        [[CHAudioPlayer sharedInstance] playHangUp];
    }
}

@end

