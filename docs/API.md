# API (`/api`) كل المسارات تحتاج Bearer token من Supabase ما عدا المذكورة
GET /health, /villages, /categories, /items, /items/{id}, /profiles/{anon_code} (بدون توكن)
POST /profile | GET,PATCH,DELETE /me
POST /uploads/check | POST /items | GET /items/mine | PATCH,DELETE /items/{id}
POST /items/{id}/requests | GET /items/{id}/requests (للمالك) | GET /requests | GET /requests/{id}
POST /requests/{id}/accept | reject | cancel {reason إجباري} | handover/start | handover/confirm
GET,POST /requests/{id}/messages
GET /notifications | POST /notifications/{id}/read | POST /reports
Admin (role=admin من قاعدة البيانات): GET /admin/reports, stats, disputes, audit | POST /admin/reports/{id}/resolve, items/{id}/remove, users/{id}/suspend, categories, villages
