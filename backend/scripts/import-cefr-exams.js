import { INITIAL_SPACES } from '../src/seed/initialData.js';
import { pool } from '../src/db/pool.js';

const LEVELS = ['A1', 'A2', 'B1', 'B2'];
const sourceQuestions = INITIAL_SPACES.en.questions;

async function main() {
  const questionsByLevel = {};

  for (const level of LEVELS) {
    questionsByLevel[level] = sourceQuestions.filter(
      q => q.level === level &&
           String(q.status || '').trim() === 'Đã xuất bản'
    );
  }

  const total = Object.values(questionsByLevel).reduce(
    (sum, list) => sum + list.length, 0
  );

  if (total !== 18) {
    throw new Error(
      `Dữ liệu nguồn có ${total} câu đã xuất bản, không phải 17. Dừng để tránh nhập thiếu.`
    );
  }

  for (const level of LEVELS) {
    for (const q of questionsByLevel[level]) {
      if (
        !q.q?.trim() ||
        !Array.isArray(q.opts) ||
        q.opts.length !== 4 ||
        !Number.isInteger(q.ans) ||
        q.ans < 0 ||
        q.ans > 3
      ) {
        throw new Error(`Câu hỏi nguồn không hợp lệ: ${q.id}`);
      }
    }
  }

  const client = await pool.connect();

  try {
    await client.query('BEGIN');

    // Dùng ngôn ngữ và quản trị viên từ đề hiện có.
    const existing = await client.query(
      `SELECT MaNN AS ma_nn, MaQTV AS ma_qtv
       FROM BAI_KIEM_TRA
       ORDER BY MaBKT
       LIMIT 1`
    );

    if (!existing.rows.length) {
      throw new Error('Không tìm thấy đề hiện có để xác định MaNN và MaQTV.');
    }

    const { ma_nn, ma_qtv } = existing.rows[0];
    const examResults = [];

    for (const level of LEVELS) {
      const questions = questionsByLevel[level];
      const title = `Đề thi Tổng hợp trình độ CEFR ${level}`;
      const duration = Math.max(6, Math.ceil(questions.length * 1.2));
      const questionIds = [];

      // Nhập câu hỏi gốc và bốn phương án.
      for (const q of questions) {
        let result = await client.query(
          `SELECT MaCH AS id
           FROM CAU_HOI
           WHERE MaNN = $1
             AND CapDo = $2
             AND NoiDungCH = $3
             AND DaXoaTam = FALSE
           LIMIT 1`,
          [ma_nn, level, q.q.trim()]
        );

        let questionId;

        if (result.rows.length) {
          questionId = result.rows[0].id;

          await client.query(
            `UPDATE CAU_HOI
             SET GiaiThich = $1
             WHERE MaCH = $2`,
            [q.exp?.trim() || null, questionId]
          );

          await client.query(
            `DELETE FROM PHUONG_AN WHERE MaCH = $1`,
            [questionId]
          );
        } else {
          result = await client.query(
            `INSERT INTO CAU_HOI
              (MaNN, MaQTV, CapDo, NoiDungCH, GiaiThich)
             VALUES ($1, $2, $3, $4, $5)
             RETURNING MaCH AS id`,
            [ma_nn, ma_qtv, level, q.q.trim(), q.exp?.trim() || null]
          );

          questionId = result.rows[0].id;
        }

        for (let i = 0; i < 4; i++) {
          await client.query(
            `INSERT INTO PHUONG_AN
              (MaCH, ThuTu, NoiDungPA, LaDapAnDung)
             VALUES ($1, $2, $3, $4)`,
            [questionId, i + 1, q.opts[i], i === q.ans]
          );
        }

        questionIds.push(questionId);
      }

      // Tạo đề hoặc cập nhật đúng đề CEFR tương ứng.
      let exam = await client.query(
        `SELECT MaBKT AS id
         FROM BAI_KIEM_TRA
         WHERE TieuDe = $1 AND CapDo = $2
         LIMIT 1`,
        [title, level]
      );

      let examId;

      if (exam.rows.length) {
        examId = exam.rows[0].id;

        await client.query(
          `UPDATE BAI_KIEM_TRA
           SET ThoiGianPhut = $1,
               TrangThai = 'DaXuatBan'
           WHERE MaBKT = $2`,
          [duration, examId]
        );

        await client.query(
          `DELETE FROM BAI_KIEM_TRA_CAU_HOI WHERE MaBKT = $1`,
          [examId]
        );
      } else {
        exam = await client.query(
          `INSERT INTO BAI_KIEM_TRA
            (MaNN, MaQTV, TieuDe, CapDo, LoaiKiemTra,
             ThoiGianPhut, TrangThai)
           VALUES ($1, $2, $3, $4, 'DayDu', $5, 'DaXuatBan')
           RETURNING MaBKT AS id`,
          [ma_nn, ma_qtv, title, level, duration]
        );

        examId = exam.rows[0].id;
      }

      // Liên kết câu hỏi vào đề theo thứ tự nguồn.
      for (let i = 0; i < questionIds.length; i++) {
        await client.query(
          `INSERT INTO BAI_KIEM_TRA_CAU_HOI (MaBKT, MaCH, ThuTu)
           VALUES ($1, $2, $3)`,
          [examId, questionIds[i], i + 1]
        );
      }

      examResults.push({
        level,
        examId,
        questionCount: questionIds.length
      });
    }

    await client.query('COMMIT');

    console.log('\nNHẬP 4 ĐỀ CEFR THÀNH CÔNG');
    console.table(examResults);
    console.log(`Tổng số câu hỏi: ${total}`);
  } catch (error) {
    await client.query('ROLLBACK');
    console.error('Nhập dữ liệu thất bại. Đã rollback toàn bộ:', error.message);
    process.exitCode = 1;
  } finally {
    client.release();
    await pool.end();
  }
}

main().catch(async error => {
  console.error(error);
  await pool.end();
  process.exitCode = 1;
});
