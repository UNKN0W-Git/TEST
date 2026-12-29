
BEGIN;

-- Khóa hai bảng để tránh cấp trùng mã khi thêm dữ liệu.
LOCK TABLE BO_TU_VUNG IN SHARE ROW EXCLUSIVE MODE;
LOCK TABLE TU_VUNG IN SHARE ROW EXCLUSIVE MODE;

-- Kiểm tra tài khoản và ngôn ngữ.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM NGON_NGU WHERE MaNN = 'en') THEN
        RAISE EXCEPTION 'Không tìm thấy ngôn ngữ en';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM QUAN_TRI_NOI_DUNG WHERE MaND = 4) THEN
        RAISE EXCEPTION 'Không tìm thấy quản trị nội dung MaND = 4';
    END IF;
END $$;

-- Dữ liệu 4 chủ đề.
CREATE TEMP TABLE tmp_topics (
    tenbo VARCHAR,
    capdo VARCHAR,
    chude VARCHAR
) ON COMMIT DROP;

INSERT INTO tmp_topics VALUES
('Daily Life - Cuộc sống hằng ngày', 'A1', 'Daily Life'),
('Food & Drinks - Đồ ăn và thức uống', 'A1', 'Food & Drinks'),
('Travel - Du lịch', 'A2', 'Travel'),
('Education & Work - Học tập và công việc', 'A2', 'Education & Work');

-- Thêm các bộ từ chưa tồn tại.
INSERT INTO BO_TU_VUNG (
    MaNN, MaQTV, TenBo, CapDo, ChuDe, TrangThai
)
SELECT
    'en',
    4,
    t.tenbo,
    t.capdo,
    t.chude,
    'DaXuatBan'
FROM tmp_topics t
WHERE NOT EXISTS (
    SELECT 1
    FROM BO_TU_VUNG b
    WHERE b.MaNN = 'en'
      AND b.TenBo = t.tenbo
);
SELECT
    (SELECT COALESCE(MAX(MaBo), 0) FROM BO_TU_VUNG)
       + ROW_NUMBER() OVER (ORDER BY t.tenbo),
    'en',
    4,
    t.tenbo,
    t.capdo,
    t.chude,
    'DaXuatBan'
FROM tmp_topics t
WHERE NOT EXISTS (
    SELECT 1
    FROM BO_TU_VUNG b
    WHERE b.MaNN = 'en' AND b.TenBo = t.tenbo
);

-- Dữ liệu 32 từ vựng.
CREATE TEMP TABLE tmp_words (
    tenbo VARCHAR,
    tugoc VARCHAR,
    ipa VARCHAR,
    nghia VARCHAR,
    vidu TEXT
) ON COMMIT DROP;

INSERT INTO tmp_words VALUES
-- DAILY LIFE
('Daily Life - Cuộc sống hằng ngày', 'Wake up', '/weɪk ʌp/', 'Thức dậy', 'I wake up at six every morning.'),
('Daily Life - Cuộc sống hằng ngày', 'Brush', '/brʌʃ/', 'Đánh răng; chải', 'I brush my teeth twice a day.'),
('Daily Life - Cuộc sống hằng ngày', 'Breakfast', '/ˈbrekfəst/', 'Bữa sáng', 'I have breakfast with my family.'),
('Daily Life - Cuộc sống hằng ngày', 'Shower', '/ˈʃaʊər/', 'Tắm vòi sen', 'I take a shower before work.'),
('Daily Life - Cuộc sống hằng ngày', 'Commute', '/kəˈmjuːt/', 'Đi lại giữa nhà và nơi làm việc', 'I commute by bus every day.'),
('Daily Life - Cuộc sống hằng ngày', 'Relax', '/rɪˈlæks/', 'Thư giãn', 'I relax after finishing my homework.'),
('Daily Life - Cuộc sống hằng ngày', 'Chores', '/tʃɔːrz/', 'Việc nhà', 'I do household chores on Sunday.'),
('Daily Life - Cuộc sống hằng ngày', 'Routine', '/ruːˈtiːn/', 'Thói quen; lịch sinh hoạt', 'Reading is part of my daily routine.'),

-- FOOD & DRINKS
('Food & Drinks - Đồ ăn và thức uống', 'Vegetable', '/ˈvedʒtəbəl/', 'Rau củ', 'You should eat more vegetables.'),
('Food & Drinks - Đồ ăn và thức uống', 'Fruit', '/fruːt/', 'Trái cây', 'Apples are my favorite fruit.'),
('Food & Drinks - Đồ ăn và thức uống', 'Ingredient', '/ɪnˈɡriːdiənt/', 'Nguyên liệu', 'We need fresh ingredients for this dish.'),
('Food & Drinks - Đồ ăn và thức uống', 'Delicious', '/dɪˈlɪʃəs/', 'Ngon', 'This soup is very delicious.'),
('Food & Drinks - Đồ ăn và thức uống', 'Beverage', '/ˈbevərɪdʒ/', 'Đồ uống', 'Water is a healthy beverage.'),
('Food & Drinks - Đồ ăn và thức uống', 'Hungry', '/ˈhʌŋɡri/', 'Đói bụng', 'I am hungry after the long walk.'),
('Food & Drinks - Đồ ăn và thức uống', 'Recipe', '/ˈresəpi/', 'Công thức nấu ăn', 'My mother shared a new recipe.'),
('Food & Drinks - Đồ ăn và thức uống', 'Healthy', '/ˈhelθi/', 'Lành mạnh; tốt cho sức khỏe', 'Eating vegetables is healthy.'),

-- TRAVEL
('Travel - Du lịch', 'Destination', '/ˌdestɪˈneɪʃən/', 'Điểm đến', 'Da Nang is a popular travel destination.'),
('Travel - Du lịch', 'Luggage', '/ˈlʌɡɪdʒ/', 'Hành lý', 'Please put your luggage here.'),
('Travel - Du lịch', 'Passport', '/ˈpæspɔːrt/', 'Hộ chiếu', 'You need a passport to travel abroad.'),
('Travel - Du lịch', 'Reservation', '/ˌrezərˈveɪʃən/', 'Sự đặt chỗ', 'I made a hotel reservation online.'),
('Travel - Du lịch', 'Journey', '/ˈdʒɜːrni/', 'Hành trình', 'The journey takes three hours.'),
('Travel - Du lịch', 'Explore', '/ɪkˈsplɔːr/', 'Khám phá', 'We want to explore the old town.'),
('Travel - Du lịch', 'Accommodation', '/əˌkɑːməˈdeɪʃən/', 'Chỗ ở', 'The accommodation is near the beach.'),
('Travel - Du lịch', 'Departure', '/dɪˈpɑːrtʃər/', 'Sự khởi hành', 'Our departure time is eight o’clock.'),

-- EDUCATION & WORK
('Education & Work - Học tập và công việc', 'Assignment', '/əˈsaɪnmənt/', 'Bài tập được giao', 'I finished my English assignment.'),
('Education & Work - Học tập và công việc', 'Deadline', '/ˈdedlaɪn/', 'Hạn chót', 'The deadline is next Friday.'),
('Education & Work - Học tập và công việc', 'Colleague', '/ˈkɑːliːɡ/', 'Đồng nghiệp', 'My colleague helped me with the report.'),
('Education & Work - Học tập và công việc', 'Meeting', '/ˈmiːtɪŋ/', 'Cuộc họp', 'We have a team meeting this afternoon.'),
('Education & Work - Học tập và công việc', 'Improve', '/ɪmˈpruːv/', 'Cải thiện', 'I want to improve my English skills.'),
('Education & Work - Học tập và công việc', 'Skill', '/skɪl/', 'Kỹ năng', 'Communication is an important skill.'),
('Education & Work - Học tập và công việc', 'Project', '/ˈprɑːdʒekt/', 'Dự án', 'Our project is almost complete.'),
('Education & Work - Học tập và công việc', 'Knowledge', '/ˈnɑːlɪdʒ/', 'Kiến thức', 'Reading helps us gain knowledge.');

-- Thêm từ vựng, không thêm trùng từ trong cùng một bộ.
INSERT INTO TU_VUNG (
    MaBo, TuGoc, PhienAmIPA, Nghia, ViDu
)
SELECT
    b.MaBo,
    w.tugoc,
    w.ipa,
    w.nghia,
    w.vidu
FROM tmp_words w
JOIN BO_TU_VUNG b
    ON b.MaNN = 'en'
   AND b.TenBo = w.tenbo
WHERE NOT EXISTS (
    SELECT 1
    FROM TU_VUNG t
    WHERE t.MaBo = b.MaBo
      AND LOWER(t.TuGoc) = LOWER(w.tugoc)
);
SELECT
    (SELECT COALESCE(MAX(MaTV), 0) FROM TU_VUNG)
       + ROW_NUMBER() OVER (ORDER BY b.MaBo, w.tugoc),
    b.MaBo,
    w.tugoc,
    w.ipa,
    w.nghia,
    w.vidu
FROM tmp_words w
JOIN BO_TU_VUNG b
    ON b.MaNN = 'en' AND b.TenBo = w.tenbo
WHERE NOT EXISTS (
    SELECT 1
    FROM TU_VUNG t
    WHERE t.MaBo = b.MaBo
      AND LOWER(t.TuGoc) = LOWER(w.tugoc)
);

-- Kiểm tra kết quả trước khi commit.
SELECT
    b.MaBo,
    b.TenBo,
    b.CapDo,
    COUNT(t.MaTV) AS SoTuVung
FROM BO_TU_VUNG b
LEFT JOIN TU_VUNG t ON t.MaBo = b.MaBo
WHERE b.TenBo IN (
    'Daily Life - Cuộc sống hằng ngày',
    'Food & Drinks - Đồ ăn và thức uống',
    'Travel - Du lịch',
    'Education & Work - Học tập và công việc'
)
GROUP BY b.MaBo, b.TenBo, b.CapDo
ORDER BY b.MaBo;

COMMIT;
