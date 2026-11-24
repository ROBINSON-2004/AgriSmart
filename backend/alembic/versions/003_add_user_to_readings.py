"""add_user_to_readings

Revision ID: 003_add_user_to_readings
Revises: 002_add_users_table
Create Date: 2026-11-19 12:35:00.000000

"""
from typing import Sequence, Union
from alembic import op
import sqlalchemy as sa

revision: str = '003_add_user_to_readings'
down_revision: Union[str, None] = '002_add_users_table'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None

def upgrade() -> None:
    op.add_column(
        'lecturas_sensores',
        sa.Column('id_usuario', sa.Integer(), nullable=True),
        schema='agrismart'
    )
    op.create_foreign_key(
        'fk_lecturas_sensores_id_usuario',
        'lecturas_sensores',
        'usuarios',
        ['id_usuario'],
        ['id_usuario'],
        source_schema='agrismart',
        referent_schema='agrismart',
        ondelete='SET NULL'
    )
    op.create_index(
        'ix_agrismart_lecturas_id_usuario',
        'lecturas_sensores',
        ['id_usuario'],
        unique=False,
        schema='agrismart'
    )

def downgrade() -> None:
    op.drop_constraint('fk_lecturas_sensores_id_usuario', 'lecturas_sensores', schema='agrismart', type_='foreignkey')
    op.drop_index('ix_agrismart_lecturas_id_usuario', table_name='lecturas_sensores', schema='agrismart')
    op.drop_column('lecturas_sensores', 'id_usuario', schema='agrismart')
