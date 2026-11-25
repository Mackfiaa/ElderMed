from secrets import token_urlsafe
from uuid import uuid4

import pytest
from pydantic import SecretStr

from app.linking.service import digest_code, parse_code


def test_code_and_qr_keep_leading_zero_and_bind_token_id():
    token_id = uuid4()
    assert parse_code(" 012-345 ") == ("012345", None)
    assert parse_code(
        f"eldermed://link?token={token_id}&code=012345&single_use=true"
    ) == ("012345", token_id)
    key = SecretStr(token_urlsafe(32))
    assert digest_code("012345", key) == digest_code("012345", key)
    assert digest_code("012345", key) != digest_code(
        "012345", SecretStr(token_urlsafe(32))
    )


@pytest.mark.parametrize(
    "value",
    [
        "12345",
        "1234567",
        "１２３４５６",
        "https://example.invalid/?code=123456",
        "eldermed://link?code=123456",
        "text 123456",
    ],
)
def test_other_payloads_do_not_resolve(value):
    assert parse_code(value) == (None, None)
