# DABSHA — منصة تعلم البرمجة
واجهة React + Vite باللغة العربية وRTL، مع تكامل Supabase.

## التشغيل المحلي
1. ثبّت Node.js 18 أو أحدث.
2. شغّل `npm install`.
3. انسخ `.env.example` إلى `.env` وضع `VITE_SUPABASE_URL` و`VITE_SUPABASE_ANON_KEY`.
4. شغّل `npm run dev`.

## إعداد قاعدة البيانات
في Supabase افتح SQL Editor وشغّل كامل `supabase/schema.sql`.

## إعداد آمن لإنشاء حسابات الطلاب
لا تضع `service_role` في المتصفح مطلقاً.
انشر Edge Function:
`supabase functions deploy admin-create-student`
ثم أضف سر `SUPABASE_SERVICE_ROLE_KEY` إلى أسرار Supabase Functions.
الدالة تتحقق أن المستخدم الحالي مدير قبل إنشاء الطالب.
لإضافة مدير أول مرة: أنشئ مستخدماً من Supabase Auth، ثم أضف صفه إلى `profiles` مع `role='admin'` من SQL Editor.

## متغيرات البيئة
`.env.example` يحتوي المتغيرات المطلوبة للواجهة. استخدم مفتاح anon/publishable فقط في الواجهة.

## ما يلزم قبل النشر النهائي
- إعداد مشروع Supabase فعلياً وتشغيل SQL ونشر Edge Functions.
- إضافة رابط المشروع ومفتاح anon إلى متغيرات بيئة الاستضافة.
- إنشاء أول مدير وإضافة الطلاب والمحتوى التعليمي.
- ربط نطاق واستضافة (مثل Vercel أو Netlify).
- إضافة سياسات الخصوصية وشروط الاستخدام وبيانات التواصل.
