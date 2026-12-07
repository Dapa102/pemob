"""bukti kegiatan

Revision ID: 0004
Revises: 0003
Create Date: 2026-11-16

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision: str = "0004"
down_revision: Union[str, None] = "0003"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    # Path relatif foto bukti, misalnya "uploads/3f2a....jpg".
    op.add_column(
        "kegiatan",
        sa.Column("bukti", sa.String(255), nullable=True),
    )


def downgrade() -> None:
    op.drop_column("kegiatan", "bukti")
