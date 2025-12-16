//
//  CHGBVideoChatUserInviteView.m

#import "CHGBVideoChatUserInviteView.h"
#import "UIImageView+WebCacheTform.h"

@interface CHGBVideoChatUserInviteView ()

@property (nonatomic, assign) BOOL isSource;

@property (nonatomic, assign) WebRTCChatType chatType;

@property (nonatomic, strong) UIImageView *avatarView;

@property (nonatomic, strong) UILabel *nameLabel;

@property (nonatomic, strong) UILabel *descLabel;

@property (nonatomic, strong) Conversation *conversation;

@property (nonatomic, copy) NSString *waitTimerName;

@property (nonatomic, assign) NSInteger waitCount;

@property (nonatomic, copy) NSString *originDescStr;

@end

@implementation CHGBVideoChatUserInviteView

#pragma mark - Property

- (UIImageView *)avatarView{
    if (!_avatarView) {
        _avatarView = [[UIImageView alloc] init];
        _avatarView.backgroundColor = [UIColor darkGrayColor];
        _avatarView.layer.cornerRadius = 10;
        _avatarView.clipsToBounds = YES;
        [self addSubview:_avatarView];
    }
    return _avatarView;
}

- (UILabel *)nameLabel{
    if (!_nameLabel) {
        _nameLabel = [[UILabel alloc] init];
        _nameLabel.font = [UIFont systemFontOfSize:32 weight:UIFontWeightRegular];
        _nameLabel.textColor = AppColor.surface;
        _nameLabel.text = @"";
        if (_chatType == WebRTCChatTypeVideo && _isSource) {
            _nameLabel.textAlignment = NSTextAlignmentLeft;
        } else {
            _nameLabel.textAlignment = NSTextAlignmentCenter;
        }
        [self addSubview:_nameLabel];
    }
    return _nameLabel;
}

- (UILabel *)descLabel{
    if (!_descLabel) {
        _descLabel = [[UILabel alloc] init];
        _descLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightRegular];
        _descLabel.textColor = CH_HexColor(@"666666", 1.0);
        _descLabel.text = self.originDescStr;
        if (_chatType == WebRTCChatTypeVideo && _isSource) {
            _descLabel.textAlignment = NSTextAlignmentLeft;
        } else {
            _descLabel.textAlignment = NSTextAlignmentCenter;
        }
        [self addSubview:_descLabel];
    }
    return _descLabel;
}

- (NSString *)waitTimerName {
    if (!_waitTimerName) {
        _waitTimerName = [@"wait" copy];
    }
    return _waitTimerName;
}

- (NSString *)originDescStr {
    if (!_originDescStr) {
        if (_isSource) {
            _originDescStr = @"正在等待对方接受邀请";
        } else {
            _originDescStr = @"邀请你语音通话";
        }
        
    }
    return _originDescStr;
}

#pragma mark - Init

- (instancetype)initWithIsSource:(BOOL)isSource Type:(WebRTCChatType)chatType{
    self = [super init];
    if (self) {
        _isSource = isSource;
        _chatType = chatType;
        _waitCount = -1;
        [self layoutSubViewWith:chatType isSource:isSource];
        
    }
    return self;
}

#pragma mark - Method

- (void)startShowWaiting {
    _descLabel.text = [NSString stringWithFormat:@"%@.", _descLabel.text];
    __weak typeof(self) weakSelf = self;
    [[CHGCDTimerManager sharedInstance] scheduledGCDTimerWithName:self.waitTimerName interval:1.0 queue:dispatch_get_global_queue(0, 0) repeats:YES action:^{
        weakSelf.waitCount++;
        NSInteger count = weakSelf.waitCount % 3;
        dispatch_async(dispatch_get_main_queue(), ^{
            switch (count) {
                case 0:
                    weakSelf.descLabel.text = [NSString stringWithFormat:@"%@.", weakSelf.originDescStr];
                    break;
                case 1:
                case 2:
                    weakSelf.descLabel.text = [NSString stringWithFormat:@"%@.", weakSelf.descLabel.text];
                    break;
                default:
                    break;
            }
        });
    }];
}

- (void)stopShowWaiting {
    _waitCount = -1;
    _descLabel.text = _originDescStr;
    [[CHGCDTimerManager sharedInstance] cancelTimerWithName:_waitTimerName];
}

- (void)layoutSubViewWith:(WebRTCChatType)chatType isSource:(BOOL)isSource {
    if (_isSource && chatType == WebRTCChatTypeVideo) {
        [self.avatarView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.left.bottom.equalTo(self);
            make.width.height.equalTo(@69);
        }];
        [self.nameLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.avatarView.mas_right).offset(10);
            make.right.equalTo(self).offset(-24);
            make.height.greaterThanOrEqualTo(@32);
        }];
        [self.descLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.avatarView.mas_right).offset(10);
            make.bottom.equalTo(self).offset(-5);
            make.height.greaterThanOrEqualTo(@16);
            make.width.equalTo(@200);
        }];
    } else {
        [self.avatarView mas_remakeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(self);
            make.centerX.equalTo(self);
            make.width.height.equalTo(@116);
        }];
        [self.nameLabel mas_remakeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(self.avatarView.mas_bottom).offset(15);
            make.width.equalTo(self);
            make.height.greaterThanOrEqualTo(@32);
        }];
        [self.descLabel mas_remakeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(self.nameLabel.mas_bottom).offset(15);
            make.centerX.equalTo(self);
            make.width.greaterThanOrEqualTo(@120);
            make.height.greaterThanOrEqualTo(@16);
        }];
        if (isSource) {
            _descLabel.text = @"正在等待对方接受邀请";
            if (_chatType == WebRTCChatTypeVideo) {
                _descLabel.textAlignment = NSTextAlignmentLeft;
                _nameLabel.textAlignment = NSTextAlignmentLeft;
            } else {
                _descLabel.textAlignment = NSTextAlignmentCenter;
                _nameLabel.textAlignment = NSTextAlignmentCenter;
            }
        } else {
            _descLabel.textAlignment = NSTextAlignmentCenter;
            _nameLabel.textAlignment = NSTextAlignmentCenter;
            if (chatType == WebRTCChatTypeAudio) {
                _descLabel.text = @"邀请你语音通话";
            } else {
                _descLabel.text = @"邀请你视频通话";
            }
        }
    }
}

- (void)setChatType:(WebRTCChatType)chatType{
    _chatType = chatType;
    [self layoutSubViewWith:_chatType isSource:_isSource];
}

- (void)setChatDescWith:(NSString *)desc {
    _descLabel.text = desc;
    _originDescStr = desc;
}

- (void)hideChatDesc {
    [_descLabel setHidden:YES];
}

- (void)setConversation:(Conversation *)conversation {
    if (conversation == nil) {
        return;
    }
    
    _conversation = conversation;
    [self.nameLabel setText:conversation.name];
    [self.avatarView web_setImageWithURL:[NSURL URLWithString:conversation.avatarURL]];
}

@end
