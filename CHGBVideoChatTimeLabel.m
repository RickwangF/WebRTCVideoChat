//
//  CHGBVideoChatTimeLabel.m

#import "CHGBVideoChatTimeLabel.h"

@interface CHGBVideoChatTimeLabel ()

@property (nonatomic, strong) UILabel *timeLabel;

@property (nonatomic, copy) NSString *chatTime;

@property (nonatomic, assign) NSInteger time;

@property (nonatomic, assign) BOOL isTight;

@property (nonatomic, copy) NSString *timerName;

@end

@implementation CHGBVideoChatTimeLabel

#pragma mark - Property

- (UILabel *)timeLabel{
    if (!_timeLabel) {
        _timeLabel = [[UILabel alloc] init];
        _timeLabel.textColor = AppColor.surface;
        _timeLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];
        _timeLabel.textAlignment = NSTextAlignmentCenter;
        [self addSubview:_timeLabel];
    }
    return _timeLabel;
}

- (NSString *)timerName {
    if (!_timerName) {
        _timerName = [NSString stringWithFormat:@"%u", arc4random()];
    }
    return _timerName;
}

#pragma mark - Init

- (instancetype)init
{
    self = [super init];
    if (self) {
        [self.timeLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.edges.equalTo(self);
        }];
    }
    return self;
}

- (instancetype)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        [self.timeLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.edges.equalTo(self);
        }];
    }
    return self;
}

#pragma mark - Method

- (void)setLabelFont:(UIFont *)font {
    _timeLabel.font = font;
}

- (void)setLabelTextColor:(UIColor *)color {
    _timeLabel.textColor = color;
}

- (void)setText:(NSString *)text {
    _timeLabel.text = text;
}

- (void)setStyleTight:(BOOL)tight {
    _isTight = tight;
}

- (void)startCount {
    __weak typeof(self) weakSelf = self;
    [[CHGCDTimerManager sharedInstance] scheduledGCDTimerWithName:self.timerName interval:1.0 queue:nil repeats:YES action:^{
        weakSelf.time++;
        NSInteger hours = 0;
        NSInteger minutes = 0;
        NSInteger seconds = 0;
        NSString *minutesStr;
        NSString *secondsStr;
        
        hours = weakSelf.time / 3600;
        if (hours > 0) {
            minutes = (weakSelf.time - 3600 * hours) / 60;
            if (minutes > 0) {
                seconds = (weakSelf.time - 3600 * hours) - (60 * minutes);
            } else {
                seconds = (weakSelf.time - 3600 * hours);
            }
        } else {
            minutes = weakSelf.time / 60;
            if (minutes > 0) {
                seconds = (weakSelf.time - 60 * minutes);
            } else {
                seconds = weakSelf.time;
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
            if (weakSelf.isTight) {
                weakSelf.chatTime = [NSString stringWithFormat:@"%ld:%@:%@", hours, minutesStr, secondsStr];
            } else {
                weakSelf.chatTime = [NSString stringWithFormat:@"%ld : %@ : %@", hours, minutesStr, secondsStr];
            }
        } else {
            if (weakSelf.isTight) {
                weakSelf.chatTime = [NSString stringWithFormat:@"%@:%@", minutesStr, secondsStr];
            } else {
                weakSelf.chatTime = [NSString stringWithFormat:@"%@ : %@", minutesStr, secondsStr];
            }
        }
        __strong typeof(weakSelf) strongSelf = weakSelf;
        dispatch_async(dispatch_get_main_queue(), ^{
            strongSelf.timeLabel.text = weakSelf.chatTime;
        });
    }];
}

- (void)stopCount {
    [[CHGCDTimerManager sharedInstance] cancelTimerWithName:self.timerName];
}

- (void)setChatTimeValue:(NSInteger)time {
    _time = time;
}

- (NSString *)getChatTimeString {
    return _chatTime;
}

- (NSInteger)getChatTimeSeconds {
    return _time;
}

- (void)removeFromSuperview {
    [self stopCount];
    [super removeFromSuperview];
}

@end
