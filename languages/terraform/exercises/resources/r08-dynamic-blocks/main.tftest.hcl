# A zip file lists each entry in its central directory, under the signature "PK\x01\x02",
# followed by the entry's name. Decoding the bytes as ISO-8859-1 makes them searchable text.

run "writes_the_zip_under_build" {
  assert {
    condition     = try(endswith("/${output.package_path}", "/build/thumbnailer.zip") && fileexists(output.package_path), false)
    error_message = "With the default function_name, expected package_path to end in \"build/thumbnailer.zip\" and the file to exist, got ${jsonencode(output.package_path)}."
  }
}

run "zip_is_named_after_the_function" {
  variables {
    function_name = "resizer"
  }

  assert {
    condition     = try(endswith("/${output.package_path}", "/build/resizer.zip") && fileexists(output.package_path), false)
    error_message = "With function_name = \"resizer\", expected package_path to end in \"build/resizer.zip\" and the file to exist, got ${jsonencode(output.package_path)}."
  }
}

run "packs_version_plus_one_entry_per_file" {
  assert {
    condition     = try(length(regexall("PK\u0001\u0002", textdecodebase64(filebase64(output.package_path), "ISO-8859-1"))) == 3, false)
    error_message = "With the default source_files, expected 3 entries in the zip (VERSION, handler.py and settings.json), found ${try("${length(regexall("PK\u0001\u0002", textdecodebase64(filebase64(output.package_path), "ISO-8859-1")))} entries", "no zip at ${jsonencode(output.package_path)}")}."
  }

  assert {
    condition     = try(alltrue([for name in ["VERSION", "handler.py", "settings.json"] : strcontains(textdecodebase64(filebase64(output.package_path), "ISO-8859-1"), name)]), false)
    error_message = "Expected the zip to contain entries named VERSION, handler.py and settings.json; at least one is missing (zip: ${jsonencode(output.package_path)})."
  }
}

run "entries_are_named_after_the_map_keys" {
  variables {
    source_files = {
      "main.py"          = "from lib.util import resize\n"
      "lib/util.py"      = "def resize(image):\n    return image\n"
      "requirements.txt" = "pillow\n"
    }
  }

  assert {
    condition     = try(length(regexall("PK\u0001\u0002", textdecodebase64(filebase64(output.package_path), "ISO-8859-1"))) == 4, false)
    error_message = "With 3 source files, expected 4 entries in the zip (VERSION plus one per file), found ${try("${length(regexall("PK\u0001\u0002", textdecodebase64(filebase64(output.package_path), "ISO-8859-1")))} entries", "no zip at ${jsonencode(output.package_path)}")}."
  }

  assert {
    condition     = try(alltrue([for name in ["VERSION", "main.py", "lib/util.py", "requirements.txt"] : strcontains(textdecodebase64(filebase64(output.package_path), "ISO-8859-1"), name)]), false)
    error_message = "Expected entries named VERSION, main.py, lib/util.py and requirements.txt (the map's keys are the file names); at least one is missing."
  }
}

run "an_empty_map_packs_only_version" {
  variables {
    source_files = {}
  }

  assert {
    condition     = try(length(regexall("PK\u0001\u0002", textdecodebase64(filebase64(output.package_path), "ISO-8859-1"))) == 1 && strcontains(textdecodebase64(filebase64(output.package_path), "ISO-8859-1"), "VERSION"), false)
    error_message = "With source_files = {}, the dynamic block makes no blocks, so expected only the VERSION entry; found ${try("${length(regexall("PK\u0001\u0002", textdecodebase64(filebase64(output.package_path), "ISO-8859-1")))} entries", "no zip at ${jsonencode(output.package_path)}")}."
  }
}

run "hash_matches_the_zip_on_disk" {
  assert {
    condition     = try(output.source_code_hash == filebase64sha256(output.package_path), false)
    error_message = "Expected source_code_hash to be the base64 SHA-256 of the zip, ${try(filebase64sha256(output.package_path), "(no zip found)")}; got ${jsonencode(output.source_code_hash)}."
  }
}

run "changing_a_file_changes_the_hash" {
  variables {
    source_files = {
      "handler.py"    = "def handler(event, context):\n    return {\"statusCode\": 204}\n"
      "settings.json" = "{\"max_width\": 1024}\n"
    }
  }

  assert {
    condition     = output.source_code_hash != null && output.source_code_hash != run.hash_matches_the_zip_on_disk.source_code_hash
    error_message = "New content in handler.py should change the zip and its hash. Before: ${jsonencode(run.hash_matches_the_zip_on_disk.source_code_hash)}. After: ${jsonencode(output.source_code_hash)}. Is each file's content taken from the map's values?"
  }
}

run "a_new_version_changes_the_hash" {
  variables {
    app_version = "1.1.0"
  }

  assert {
    condition     = output.source_code_hash != null && output.source_code_hash != run.hash_matches_the_zip_on_disk.source_code_hash
    error_message = "A new app_version should change the VERSION file, and so the hash. Before: ${jsonencode(run.hash_matches_the_zip_on_disk.source_code_hash)}. After: ${jsonencode(output.source_code_hash)}. Is VERSION's content var.app_version?"
  }
}
