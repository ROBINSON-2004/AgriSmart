"""add_users_table

Revision ID: 002_add_users_table
Revises: 001_initial_schema
Create Date: 2026-11-19 10:55:00.000000

"""
from typing import Sequence, Union
from alembic import op
import sqlalchemy as sa

revision: str = '002_add_users_table'
down_revision: Union[str, None] = '001_initial_schema'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None

def upgrade() -> None:
    op.create_table(
        'usuarios',
        sa.Column('id_usuario', sa.Integer(), autoincrement=True, nullable=False),
        sa.Column('username', sa.String(length=50), nullable=False),
        sa.Column('hashed_password', sa.String(length=255), nullable=False),
        sa.Column('nombre_completo', sa.String(length=100), nullable=True),
        sa.Column('activo', sa.Boolean(), nullable=False, server_default=sa.text('true')),
        sa.Column('session_id', sa.String(length=64), nullable=True),
        sa.Column('creado_en', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('CURRENT_TIMESTAMP')),
        sa.Column('actualizado_en', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('CURRENT_TIMESTAMP')),
        sa.PrimaryKeyConstraint('id_usuario'),
        sa.UniqueConstraint('username'),
        schema='agrismart'
    )
    op.create_index(
        'ix_agrismart_usuarios_id_usuario', 'usuarios', ['id_usuario'], unique=False, schema='agrismart'
    )
    op.create_index(
        'ix_agrismart_usuarios_username', 'usuarios', ['username'], unique=True, schema='agrismart'
    )
    op.create_index(
        'ix_agrismart_usuarios_session_id', 'usuarios', ['session_id'], unique=False, schema='agrismart'
    )

def downgrade() -> None:
    op.drop_table('usuarios', schema='agrismart')
