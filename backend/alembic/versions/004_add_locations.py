"""add_locations

Revision ID: 004_add_locations
Revises: 003_add_user_to_readings
Create Date: 2026-11-19 13:05:00.000000

"""
from typing import Sequence, Union
from alembic import op
import sqlalchemy as sa

revision: str = '004_add_locations'
down_revision: Union[str, None] = '003_add_user_to_readings'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None

def upgrade() -> None:
    # 1. Añadir latitud y longitud a lecturas_sensores
    op.add_column(
        'lecturas_sensores',
        sa.Column('latitud', sa.Float(), nullable=True),
        schema='agrismart'
    )
    op.add_column(
        'lecturas_sensores',
        sa.Column('longitud', sa.Float(), nullable=True),
        schema='agrismart'
    )
    op.create_index(
        'ix_agrismart_lecturas_geo',
        'lecturas_sensores',
        ['latitud', 'longitud'],
        unique=False,
        schema='agrismart'
    )

    # 2. Crear tabla ubicaciones_usuarios
    op.create_table(
        'ubicaciones_usuarios',
        sa.Column('id_ubicacion', sa.BigInteger(), autoincrement=True, nullable=False),
        sa.Column('id_usuario', sa.Integer(), nullable=False),
        sa.Column('latitud', sa.Float(), nullable=False),
        sa.Column('longitud', sa.Float(), nullable=False),
        sa.Column('precision_m', sa.Float(), nullable=True),
        sa.Column('id_lectura', sa.BigInteger(), nullable=True),
        sa.Column('registrado_en', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('CURRENT_TIMESTAMP')),
        sa.ForeignKeyConstraint(['id_usuario'], ['agrismart.usuarios.id_usuario'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['id_lectura'], ['agrismart.lecturas_sensores.id_lectura'], ondelete='SET NULL'),
        sa.PrimaryKeyConstraint('id_ubicacion'),
        schema='agrismart'
    )
    op.create_index(
        'ix_agrismart_ubicaciones_usuario_fecha',
        'ubicaciones_usuarios',
        ['id_usuario', 'registrado_en'],
        unique=False,
        schema='agrismart'
    )

def downgrade() -> None:
    op.drop_table('ubicaciones_usuarios', schema='agrismart')
    op.drop_index('ix_agrismart_lecturas_geo', table_name='lecturas_sensores', schema='agrismart')
    op.drop_column('lecturas_sensores', 'longitud', schema='agrismart')
    op.drop_column('lecturas_sensores', 'latitud', schema='agrismart')
