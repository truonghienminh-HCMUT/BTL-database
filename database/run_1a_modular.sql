-- Runner module nguồn. Tạo bản gộp bằng tools/build_sql.py 1a.
:setvar ProjectRoot "."
:setvar DatabaseName "CO2013_BTL2_Coffee_1A"
:on error exit
:r "$(ProjectRoot)\database\schema\create_database.sql"
:r "$(ProjectRoot)\database\schema\session_options.sql"
:r "$(ProjectRoot)\database\schema\create_tables.sql"
:r "$(ProjectRoot)\database\triggers\derived\trg_ctdh_tinhtien.sql"
:r "$(ProjectRoot)\database\triggers\derived\trg_dh_tinhphaitra.sql"
:r "$(ProjectRoot)\database\triggers\business\trg_1a_semantic.sql"
:r "$(ProjectRoot)\database\seed\seed_data.sql"
:r "$(ProjectRoot)\database\tests\run_1a_tests.sql"
