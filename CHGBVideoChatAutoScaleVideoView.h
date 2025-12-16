//
//  CHGBVideoChatAutoScaleVideoView.h

#import <UIKit/UIKit.h>
#import <WebRTC/WebRTC.h>

NS_ASSUME_NONNULL_BEGIN

@interface CHGBVideoChatAutoScaleVideoView : UIView

@property (nonatomic, strong) RTCEAGLVideoView *contentView;

- (void)videoSizeChanged:(CGSize)size;

@end

NS_ASSUME_NONNULL_END
