"""exercise instructions

Revision ID: a6c1e9d3b7f2
Revises: d4b8e2f61a07
Create Date: 2026-12-24 08:30:00.000000

"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "a6c1e9d3b7f2"
down_revision: str | Sequence[str] | None = "d4b8e2f61a07"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column("exercises", sa.Column("instructions", sa.Text(), nullable=True))


def downgrade() -> None:
    op.drop_column("exercises", "instructions")
