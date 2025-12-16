//
//  CHGBVideoChatTool.h

#import <Foundation/Foundation.h>
#import <WebRTC/WebRTC.h>

@class IMessage;

NS_ASSUME_NONNULL_BEGIN

// 发送PeerMessage成功的Block
typedef void(^sendVideoChatMessageCompleteBlock)(IMessage *message);

/// 视频通话的摄像头位置枚举
typedef NS_ENUM(NSInteger, WebRTCVideoDevicePosition) {
    WebRTCVideoDevicePositionFront,
    WebRTCVideoDevicePositionBack
};

/// 音视频通话类型的枚举
typedef NS_ENUM(NSInteger, WebRTCChatType) {
    WebRTCChatTypeVideo,
    WebRTCChatTypeAudio
};

/// 音视频通话的状态枚举
typedef NS_ENUM(NSInteger, WebRTCVideoChatStatus) {
    WebRTCVideoChatStatusInviting,          // 邀请中
    WebRTCVideoChatStatusInviteAccepted,    // 邀请已接受
    WebRTCVideoChatStatusMediaNegotiate,    // 媒体协商中
    WebRTCVideoChatStatusConnected          // 已连接
};

static NSString * const VideoChatString = @"videoChat";
static NSString * const AudioChatString = @"audioChat";

/**
 * 音视频通话工具类的代理协议，负责向音视频通话的View传达音视频通话的各种状态
 */
@protocol CHGBVideoChatToolDelegate <NSObject>

/// WebRTC状态改变的回调方法
/// @param status WebRTC状态
- (void)WebRTCStatusChanged:(WebRTCVideoChatStatus)status;

/// 本地预览视频View分辨率改变的回调方法
/// @param res 分辨率
- (void)localVideoResolutionChanged:(CGSize)res;

/// WebRTC连接成功后更新UI的回调方法
- (void)updateUIToConnectedStatus;

/// 视频通话切换到音频通话的UI更新方法
- (void)switchVideoUIToAudioUI;

/// 需要关闭通话页面的方法，没有提示文字的立即关闭
- (void)needCloseView;

/// 携带提示信息的关闭通话页面的方法，提示信息展示后延时进行关闭
/// @param message 提示信息
- (void)needCloseViewWithMessage:(NSString *)message;

/// 视频通话类型转换为音频通话
- (void)chatTypeSwitchedToAudio;

/// 扬声器打开后的回调方法
- (void)speakerSwitchedOn;

/// 扬声器关闭后的回调方法
- (void)speakerSwitchedOff;

/// 静音后的回调方法
- (void)didMute;

/// 取消静音后的回调方法
- (void)didUnmute;

/// 使用白色字体进行提示的方法，提示信息展示后会自动消失
/// @param message 提示信息
- (void)alertWithMessage:(NSString *)message;

/// 使用黑色背景，白色字体进行提示的方法，提示信息展示后会自动消息
/// @param message 提示信息
- (void)toastAlertWithMessage:(NSString *)message;

/// 使用黑色背景，白色字体进行提示的方法，提示信息不会自动消失
/// @param message 提示信息
- (void)steadyToastAlertWithMessage:(NSString *)message;

/// 使用移动网络进行视频通话时弹出确认对话框的方法
- (void)alertWWANChatConfirm;

@end

/**
 * 音视频通话工具类的刷新代理协议
 */
@protocol CHGBVideoChatToolRefreshDelegate <NSObject>

/// 新的PeerMessage已经发送的回调方法，用于IM单聊页面的聊天信息插入
/// @param message 聊天信息
- (void)newMessageSend:(IMessage *)message;

@end

/**
 * 音视频通话的工具类，具有发送聊天邀请信息，结束信息，WebRTC信令交互，状态管理，计时管理等功能，音视频通话的主要业务逻辑承载体
 */
@interface CHGBVideoChatTool : NSObject

/// 单例的共享实例
@property (nonatomic, strong, class) CHGBVideoChatTool *sharedInstance;

/// 代理对象
@property (nonatomic, weak) id<CHGBVideoChatToolDelegate> delegate;

/// 刷新代理对象
@property (nonatomic, weak) id<CHGBVideoChatToolRefreshDelegate> refreshDelegate;

/// 音视频通话的发起者的IMUID
@property (nonatomic, copy) NSString *sourceUID;

/// 音视频通话的接听者的IMUID
@property (nonatomic, copy) NSString *targetUID;

/// 音视频通话的类型
@property (nonatomic, assign) WebRTCChatType chatType;

/// 音视频通话的状态
@property (nonatomic, assign) WebRTCVideoChatStatus status;

/// 获取可用的通话邀请者时，决定是否携带deviceID进行查询
@property (nonatomic, assign) BOOL needDeviceID;

/// 是否是扬声器播放音频
@property (nonatomic, assign) BOOL isSpeaker;

/// 音视频通话工具类单例的初始化方法
/// @param sourceID 通话的发起者IMUID
/// @param targetID 通话的接听者IMUID
/// @param chatType 通话的类型
+ (void)initWebRTCWithSourceID:(NSString *)sourceID
                      TargetID:(NSString *)targetID
                      chatType:(WebRTCChatType)chatType;

/// 判断当前是否有音视频通话
- (BOOL)hasVideoChatNow;

/// 根据通话邀请信息获取音视频通话的类型
/// @param message 邀请信息
/// @result 0: 视频通话，1:音频通话
- (NSInteger) getVideoChatTypeWithIMessage:(IMessage *)message;

/// 根据PeerMessage获取聊天信息的cmd字段
/// @param message PeerMessage
/// @result cmd为call表示聊天邀请信息，其他无意义
- (NSString *)getVideoChatCmdWithIMessage:(IMessage *)message;

/// 准备发送通话邀请
- (void)prepareSendVideoChatInvite;

/// 检查是否需要提示使用移动网络进行音视频通话
- (void)checkNeedShowWWANConfirm;

/// 更新音视频通话双方的通话状态
/// @param status 1：忙线中 0:空闲中
- (void)reportVideoChatStatusWithStatus:(NSInteger)status;

/// 发送音视频通话邀请信息
/// @param chatType 音视频通话类型 0:视频通话 1:音频通话
- (void)sendVideoChatInviteMessageWithChatType:(WebRTCChatType)chatType;

/// 发送通话结束信息，用于正常结束通话
/// @param chatType 音视频通话类型
/// @param content 结束信息
/// @param sendCompleteBlock 发送信息完成后的回调
- (void)sendVideoChatEndMessageWithChatType:(WebRTCChatType)chatType
                                    Content:(NSString *)content
                          SendCompleteBlock:(sendVideoChatMessageCompleteBlock)sendCompleteBlock;

/// 发送通话结束信息，用于被踢时结束通话
/// @param completeBlock 发送信息完成后的回调
- (void)sendChatEndWithCompleteBlock:(void(^)(void))completeBlock;

/// 开始预览视频采集
/// @param videoView 本地视频采集的预览视图
- (void)startPreviewWithVideoView:(UIView<RTCVideoRenderer> *)videoView;

/// 设置远程视频流的视频视图
/// @param videoView 远程视频视图
- (void)setRemoteVideoView:(UIView<RTCVideoRenderer> *)videoView;

/// 通话RTMessage发送忙线信息
- (void)sendRTBusy;

/// 发送忙线信息
/// @param sourceID 通话邀请者IMUID
/// @param targetID 通话接听者IMUID
/// @param chatType 音视频通话通话类型
- (void)sendRTBusyWithSourceID:(NSString *)sourceID TargetID:(NSString *)targetID ChatType:(WebRTCChatType)chatType;

/// 发送忙线信息
/// @param sourceID 通话邀请者IMUID
/// @param targetID 通话接听者IMUID
/// @param chatType 音视频通话通话类型
- (void)sendVideoChatBusyMessageWithSourceID:(NSString *)sourceID
                                    TargetID:(NSString *)targetID
                                    ChatType:(WebRTCChatType)chatType;

/// 接听方发送接听方接听的信息
- (void)sendTargetJoind;

/// 接听方发送拒绝的信息
- (void)sendDecline;

/// 通话邀请方发送取消通话的
- (void)sendCancel;

/// 双方发送通话结束信息的方法
- (void)sendChatEnd;

/// 切换摄像头的方法
- (void)switchCamera;

/// 配置听筒播放音频
- (void)configEarPhoneAudioSession;

/// 配置扬声器播放音频
- (void)configSpeakerAudioSession;

/// 打开扬声器
- (void)switchSpeakerOn;

/// 关闭扬声器
- (void)switchSpeakerOff;

/// 视频通话切音频通话
- (void)switchVideoChatToAudioChat;

/// 静音
- (void)mute;

/// 取消静音
- (void)unmute;

/// 销毁当前实例
- (void)destroyCurrent;

@end

NS_ASSUME_NONNULL_END
