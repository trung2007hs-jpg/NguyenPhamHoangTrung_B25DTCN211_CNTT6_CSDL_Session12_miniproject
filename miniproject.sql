CREATE DATABASE srs;
USE srs ;
-- bảng người dùng
CREATE TABLE Users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);
-- bài đăng
CREATE TABLE Posts (
    post_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
	FOREIGN KEY (user_id) REFERENCES Users(user_id)
);
-- Bảng bình luận 
CREATE TABLE Comments (
    comment_id INT AUTO_INCREMENT PRIMARY KEY,
    post_id INT NOT NULL,
    user_id INT NOT NULL,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
	FOREIGN KEY (post_id) REFERENCES Posts(post_id) ,
	FOREIGN KEY (user_id) REFERENCES Users(user_id)
);
-- Bạn bè
CREATE TABLE Friends (
    user_id INT NOT NULL,
    friend_id INT NOT NULL,
    status VARCHAR(20) NOT NULL ,
    PRIMARY KEY (user_id, friend_id),
	FOREIGN KEY (user_id) REFERENCES Users(user_id) ,
	FOREIGN KEY (friend_id) REFERENCES Users(user_id) , 
    CONSTRAINT chk_not_self_friend CHECK (user_id <> friend_id)
);

CREATE TABLE Likes (
    user_id INT NOT NULL,
    post_id INT NOT NULL,
    PRIMARY KEY (user_id, post_id),
    CONSTRAINT fk_likes_user
        FOREIGN KEY (user_id)
        REFERENCES Users(user_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT fk_likes_post
        FOREIGN KEY (post_id)
        REFERENCES Posts(post_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

INSERT INTO Users (username, password, email) VALUES
('user1', 'hashed_pass_1', 'user1@gmail.com'),
('user2', 'hashed_pass_2', 'user2@gmail.com'),
('user3', 'hashed_pass_3', 'user3@gmail.com'),
('user4', 'hashed_pass_4', 'user4@gmail.com'),
('user5', 'hashed_pass_5', 'user5@gmail.com');

INSERT INTO Posts (user_id, content) VALUES
(1, 'Bài viết của user1'),
(2, 'Bài viết của user2'),
(3, 'Bài viết của user3'),
(1, 'Bài viết thứ 2 của user1'),
(4, 'Bài viết của user4');

INSERT INTO Comments (post_id, user_id, content) VALUES
(1, 2, 'Comment của user2 vào post1'),
(1, 3, 'Comment của user3 vào post1'),
(2, 1, 'Comment của user1 vào post2'),
(3, 4, 'Comment của user4 vào post3'),
(4, 5, 'Comment của user5 vào post4');

INSERT INTO Friends (user_id, friend_id, status) VALUES
(1, 2, 'accepted'),
(1, 3, 'pending'),
(2, 3, 'accepted'),
(4, 5, 'accepted'),
(3, 5, 'pending');

INSERT INTO Likes (user_id, post_id) VALUES
(1, 1),
(2, 1),
(3, 2),
(4, 3),
(5, 4);

-- 4.1
-- REQ-01
CREATE VIEW  vw_UserInfo AS 
SELECT username, password, email, created_at
FROM Users;

SELECT * FROM vw_UserInfo;

-- REQ-02
CREATE VIEW vw_PostStatistics AS
SELECT p.post_id, c.content, u.username, count(l.post_id) AS total_like, count(c.comment_id) AS total_comment
FROM Posts p
LEFT JOIN Comments c
ON c.post_id = p.post_id
INNER JOIN Users u
ON c.user_id = u.user_id
LEFT JOIN Likes l
ON l.post_id = p.post_id
GROUP BY p.post_id, c.content, u.username;

SELECT * FROM vw_PostStatistics;

-- 4.2
-- REQ-03: Đăng ký người dùng mới
-- Sử dụng cấu trúc IF...ELSE cơ bản để kiểm tra sự tồn tại của dữ liệu trước khi chèn
DELIMITER //
CREATE PROCEDURE sp_RegisterUser(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email VARCHAR(100),
    OUT o_status INT, 
    OUT o_message VARCHAR(255)
)
BEGIN
    -- 1. Kiểm tra sự tồn tại của Email
    IF (SELECT COUNT(*) FROM Users WHERE email = p_email) > 0 THEN
        -- Nếu tồn tại
        SET o_status = 0;
        SET o_message = 'Email này đã được sử dụng.';
    ELSE
        -- 2. Nếu chưa tồn tại thì tiến hành thêm mới
        INSERT INTO Users (username, password, email) 
        VALUES (p_username, p_password, p_email);
        SET o_status = 1;
        SET o_message = 'Đăng ký tài khoản thành công!';
    END IF;
END //
DELIMITER ;

-- REQ-04: Đăng bài viết mới
DELIMITER //
CREATE PROCEDURE sp_CreatePost(
    IN p_user_id INT,
    IN p_content TEXT,
    OUT p_post_id INT
)
BEGIN
    -- Thêm bài viết mới
    INSERT INTO Posts (user_id, content) VALUES (p_user_id, p_content);
    -- Lấy mã bài viết vừa tạo bằng cách tìm ID lớn nhất của user đó
    SELECT MAX(post_id) INTO p_post_id 
    FROM Posts 
    WHERE user_id = p_user_id;
END //
DELIMITER ;

-- REQ-05: Lấy danh sách bạn bè phân trang
-- Sử dụng JOIN và các tham số LIMIT, OFFSET để phân chia dữ liệu trả về.
DELIMITER //
CREATE PROCEDURE sp_GetFriendList(
    IN p_user_id INT,
    IN p_limit INT,
    IN p_offset INT
)
BEGIN
    SELECT u.username, u.email
    FROM Friends f
    JOIN Users u ON f.friend_id = u.user_id
    WHERE f.user_id = p_user_id 
      AND f.status = 'accepted'
    LIMIT p_limit OFFSET p_offset;
END //
DELIMITER ;

-- 5.1
-- Để các bài viết mới nhất (dựa trên thời gian) 
-- hiện lên nhanh hơn khi dữ liệu lớn, tạo một Index.
CREATE INDEX idx_post_created_at ON Posts(created_at);

-- 5.2 
-- REQ-07: Xóa dữ liệu phân tầng (Cascade Delete)
-- Thay vì dùng Trigger phức tạp, cách chuẩn nhất là thiết lập lại các khóa ngoại với thuộc tính ON DELETE CASCADE. 
-- Khi xóa 1 User, các bản ghi liên quan ở bảng khác sẽ tự động mất theo.

-- Cập nhật bảng Posts
ALTER TABLE Posts DROP FOREIGN KEY Posts_ibfk_1;
ALTER TABLE Posts ADD CONSTRAINT fk_posts_user 
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE;

-- Cập nhật bảng Comments
ALTER TABLE Comments DROP FOREIGN KEY Comments_ibfk_1;
ALTER TABLE Comments DROP FOREIGN KEY Comments_ibfk_2;
ALTER TABLE Comments 
    ADD CONSTRAINT fk_comments_post FOREIGN KEY (post_id) REFERENCES Posts(post_id) ON DELETE CASCADE,
    ADD CONSTRAINT fk_comments_user FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE;

-- Cập nhật bảng Friends
ALTER TABLE Friends DROP FOREIGN KEY Friends_ibfk_1;
ALTER TABLE Friends DROP FOREIGN KEY Friends_ibfk_2;
ALTER TABLE Friends 
    ADD CONSTRAINT fk_friends_user FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE,
    ADD CONSTRAINT fk_friends_friend FOREIGN KEY (friend_id) REFERENCES Users(user_id) ON DELETE CASCADE;
