
# ==================================================
# Project: EduQuestVR
# Module: Environment Schema Validation
# Description: Development-time JSON validation
# Version: Phase 4A
# ==================================================

import json
import sys
from pathlib import Path

from jsonschema import Draft202012Validator
from jsonschema.exceptions import SchemaError


# ==================================================
# Configuration
# ==================================================

PROJECT_ROOT = Path(__file__).resolve().parent.parent

SCHEMA_FILE = (
    PROJECT_ROOT
    / "data"
    / "schemas"
    / "learning_environment.schema.json"
)

DEFAULT_ENVIRONMENT_FILE = (
    PROJECT_ROOT
    / "data"
    / "environments"
    / "python_data_structures_001.json"
)


# ==================================================
# Load JSON document
# ==================================================

def load_json(path):
    with path.open("r", encoding="utf-8") as file:
        return json.load(file)


# ==================================================
# Validate environment
# ==================================================

def validate_environment(environment_file):

    print("=" * 60)
    print("EduQuestVR - Learning Environment Validation")
    print("=" * 60)

    print(f"Schema: {SCHEMA_FILE}")
    print(f"Environment: {environment_file}")
    print()

    try:
        schema = load_json(SCHEMA_FILE)
        environment = load_json(environment_file)

        Draft202012Validator.check_schema(schema)

        print("[PASS] JSON syntax valid")
        print("[PASS] JSON Schema definition valid")

        validator = Draft202012Validator(schema)

        errors = sorted(
            validator.iter_errors(environment),
            key=lambda error: error.json_path
        )

        if errors:

            print()
            print("[FAIL] Environment validation failed")
            print()

            for index, error in enumerate(errors, start=1):

                print(f"Error {index}:")
                print(f"  Path: {error.json_path}")
                print(f"  Message: {error.message}")
                print()

            print(f"Total validation errors: {len(errors)}")

            return False

        metadata = environment["metadata"]

        print("[PASS] Environment conforms to schema")
        print()
        print(f"Environment ID: {metadata['environment_id']}")
        print(f"Title: {metadata['title']}")
        print(f"Schema version: {environment['schema_version']}")
        print(f"Content version: {metadata['content_version']}")
        print(f"Learning objectives: {len(environment['learning_objectives'])}")
        print(f"Learning stations: {len(environment['stations'])}")

        print()
        print("VALIDATION SUCCESSFUL")
        print("=" * 60)

        return True

    except FileNotFoundError as error:

        print(f"[FAIL] File not found: {error}")

    except json.JSONDecodeError as error:

        print(f"[FAIL] Invalid JSON: {error}")

    except SchemaError as error:

        print(f"[FAIL] Invalid JSON Schema: {error.message}")

    except (OSError, UnicodeError) as error:

        print(f"[FAIL] File access error: {error}")

    return False


# ==================================================
# Application entry point
# ==================================================

if __name__ == "__main__":

    environment_file = DEFAULT_ENVIRONMENT_FILE

    if len(sys.argv) > 1:

        environment_file = Path(sys.argv[1]).resolve()

    success = validate_environment(environment_file)

    sys.exit(0 if success else 1)
