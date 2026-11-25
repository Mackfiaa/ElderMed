-- Development only. Intentionally unverified and hidden from the public directory.
insert into public.partner_hospitals
    (id, name, type, address, city, phone, specialties, operating_hours)
values
    ('00000000-0000-4000-8000-000000000001', 'RS Fiktif ElderMed (DEV)',
     'Simulasi', 'Alamat simulasi', 'Kota simulasi', 'DEV', '{}', 'Simulasi')
on conflict (id) do nothing;
