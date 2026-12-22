const { Payment } = require('../models/Payment');
const { UNKNOWN_STUDENT_NAME } = require('../domain/constants');

class FinancialReportService {
    constructor({ database, financialReportRepository }) {
        this.database = database;
        this.financialReportRepository = financialReportRepository;
    }

    async generate() {
        return this.database.withConnection(async (session) => {
            const rows = await this.financialReportRepository.findAllCoursesWithEnrollmentsAndPayments(session);
            const reportByCourseId = new Map();

            for (const row of rows) {
                let courseData = reportByCourseId.get(row.course_id);
                if (!courseData) {
                    courseData = { course: row.course_title, revenue: 0, students: [] };
                    reportByCourseId.set(row.course_id, courseData);
                }

                if (row.enrollment_id === null) continue;

                const payment = row.payment_amount !== null
                    ? new Payment({
                        enrollmentId: row.enrollment_id,
                        amount: row.payment_amount,
                        status: row.payment_status
                    })
                    : null;

                if (payment && payment.isPaid()) {
                    courseData.revenue += payment.amount;
                }

                courseData.students.push({
                    student: row.student_name || UNKNOWN_STUDENT_NAME,
                    paid: payment ? payment.amount : 0
                });
            }

            return Array.from(reportByCourseId.values());
        });
    }
}

module.exports = { FinancialReportService };
