begin;

-- Comprobar que el bucket sea privado y tenga las tres imágenes.
do $$
begin
  if not exists (
    select 1
    from storage.buckets
    where id = 'ecg-images'
      and public = false
  ) then
    raise exception 'The ecg-images bucket must exist and be private.';
  end if;

  if (
    select count(*)
    from storage.objects
    where bucket_id = 'ecg-images'
      and name in (
        'case-01.png',
        'case-02.png',
        'case-03.png'
      )
  ) <> 3 then
    raise exception 'The three ECG images were not found.';
  end if;
end;
$$;

-- Relacionar las imágenes con los casos gratuitos.
do $$
declare
  updated_cases integer;
begin
  update public.ecg_cases as c
  set
    image_path = images.file_name,
    is_published = true
  from (
    values
      ('Case 01', 'case-01.png'),
      ('Case 02', 'case-02.png'),
      ('Case 03', 'case-03.png')
  ) as images(case_title, file_name)
  where c.title = images.case_title
    and c.is_free = true;

  get diagnostics updated_cases = row_count;

  if updated_cases <> 3 then
    raise exception 'Expected exactly three matching free cases.';
  end if;
end;
$$;

-- Permitir leer únicamente imágenes de casos gratuitos publicados.
create policy "Read images for published free cases"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'ecg-images'
  and exists (
    select 1
    from public.ecg_cases as c
    where c.image_path = storage.objects.name
      and c.is_free = true
      and c.is_published = true
  )
);

commit;

-- Mostrar el resultado.
select title, image_path, is_published
from public.ecg_cases
where is_free = true
order by display_order;