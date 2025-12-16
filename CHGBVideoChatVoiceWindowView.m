//
//  CHGBVideoChatVoiceWindowView.m
//

#import "CHGBVideoChatVoiceWindowView.h"
#import "CHGBVideoChatTimeLabel.h"

@interface CHGBVideoChatVoiceWindowView ()

@property (nonatomic, strong) CHGBVideoChatTimeLabel *timeLabel;

@property (nonatomic, strong) UIImageView *phoneView;

@end

@implementation CHGBVideoChatVoiceWindowView

#pragma mark - Property

- (CHGBVideoChatTimeLabel *)timeLabel {
    if (!_timeLabel) {
        _timeLabel = [[CHGBVideoChatTimeLabel alloc] init];
        [_timeLabel setText:@"等待接听"];
        [_timeLabel setLabelFont:[UIFont systemFontOfSize:12 weight:UIFontWeightMedium]];
        [_timeLabel setLabelTextColor: [UIColor colorWithRed:53.0/255 green:188.0/255 blue:44.0/255 alpha:1.0]];
        [self addSubview:_timeLabel];
    }
    return _timeLabel;
}

- (UIImageView *)phoneView {
    if (!_phoneView) {
        _phoneView = [[UIImageView alloc] init];
        _phoneView.image = [UIImage imageNamed:@"voice_chat_green"];
        [self addSubview:_phoneView];
    }
    return _phoneView;
}

#pragma mark - Init

- (instancetype)init
{
    self = [super init];
    if (self) {
        self.backgroundColor = AppColor.surface;
        self.layer.cornerRadius = 8;
        self.clipsToBounds = YES;
        [self initView];
    }
    return self;
}

- (instancetype)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = AppColor.surface;
        self.layer.cornerRadius = 8;
        self.clipsToBounds = YES;
        [self initView];
    }
    return self;
}

#pragma mark - Method

- (void)initView {
    [self.phoneView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(self);
        make.top.equalTo(self).offset(8);
        make.width.height.equalTo(@30);
    }];
    [self.timeLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.bottom.equalTo(self).offset(-8);
        make.left.right.equalTo(self);
        make.centerX.equalTo(self);
    }];
}

- (void)setTime:(NSInteger)time {
    [self.timeLabel setChatTimeValue:time];
}

- (void)startTimerCount {
    [self.timeLabel startCount];
}

@end
