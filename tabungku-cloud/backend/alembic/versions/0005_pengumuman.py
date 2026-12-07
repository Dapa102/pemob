"""pengumuman

Revision ID: 0005
Revises: 0004
Create Date: 2026-11-23

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision: str = "0005"
down_revision: Union[str, None] = "0004"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        "pengumuman",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("judul", sa.String(120), nullable=False),
        sa.Column("isi", sa.String(1000), nullable=False),
        sa.Column("mulai", sa.Date(), nullable=False),
        sa.Column("selesai", sa.Date(), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(),
            nullable=False,
            server_default=sa.func.now(),
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(),
            nullable=False,
            server_default=sa.func.now(),
        ),
    )
    op.create_index("ix_pengumuman_mulai", "pengumuman", ["mulai"])
    op.create_index("ix_pengumuman_selesai", "pengumuman", ["selesai"])


def downgrade() -> None:
    op.drop_index("ix_pengumuman_selesai", table_name="pengumuman")
    op.drop_index("ix_pengumuman_mulai", table_name="pengumuman")
    op.drop_table("pengumuman")
