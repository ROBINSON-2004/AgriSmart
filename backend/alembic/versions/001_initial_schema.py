"""initial_schema

Revision ID: 001_initial_schema
Revises: 
Create Date: 2026-11-17 16:30:00.000000

"""
from typing import Sequence, Union
from alembic import op
import sqlalchemy as sa

revision: str = '001_initial_schema'
down_revision: Union[str, None] = None
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None

def upgrade() -> None:
    # 1. Asegurar la existencia del esquema agrismart
    op.execute("CREATE SCHEMA IF NOT EXISTS agrismart;")

    # 2. Creación de la tabla 'nodos'
    op.create_table(
        'nodos',
        sa.Column('id_nodo', sa.Integer(), autoincrement=True, nullable=False),
        sa.Column('dev_eui', sa.String(length=16), nullable=False),
        sa.Column('nombre', sa.String(length=100), nullable=False),
        sa.Column('parcela', sa.String(length=100), nullable=False),
        sa.Column('activo', sa.Boolean(), nullable=False, server_default=sa.text('true')),
        sa.Column('creado_en', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('CURRENT_TIMESTAMP')),
        sa.PrimaryKeyConstraint('id_nodo'),
        sa.UniqueConstraint('dev_eui'),
        schema='agrismart'
    )
    op.create_index(
        'ix_agrismart_nodos_id_nodo', 'nodos', ['id_nodo'], unique=False, schema='agrismart'
    )
    op.create_index(
        'ix_agrismart_nodos_dev_eui', 'nodos', ['dev_eui'], unique=True, schema='agrismart'
    )
    op.create_index(
        'ix_agrismart_nodos_parcela', 'nodos', ['parcela'], unique=False, schema='agrismart'
    )

    # 3. Creación de la tabla 'lecturas_sensores'
    op.create_table(
        'lecturas_sensores',
        sa.Column('id_lectura', sa.BigInteger(), autoincrement=True, nullable=False),
        sa.Column('id_nodo', sa.Integer(), nullable=False),
        sa.Column('temp_ambiente', sa.Float(), nullable=True),
        sa.Column('humedad_ambiente', sa.Float(), nullable=True),
        sa.Column('temp_termopar', sa.Float(), nullable=True),
        sa.Column('humedad_suelo', sa.Float(), nullable=True),
        sa.Column('ph_agua', sa.Float(), nullable=True),
        sa.Column('rssi', sa.Float(), nullable=True),
        sa.Column('snr', sa.Float(), nullable=True),
        sa.Column('registrado_en', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('CURRENT_TIMESTAMP')),
        sa.Column('medido_en', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('CURRENT_TIMESTAMP')),
        sa.Column('f_cnt', sa.BigInteger(), nullable=True),
        sa.Column('bateria_voltaje', sa.Float(), nullable=True),
        sa.ForeignKeyConstraint(['id_nodo'], ['agrismart.nodos.id_nodo'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id_lectura'),
        schema='agrismart'
    )
    op.create_index(
        'ix_agrismart_lecturas_id_lectura', 'lecturas_sensores', ['id_lectura'], unique=False, schema='agrismart'
    )
    op.create_index(
        'ix_agrismart_lecturas_id_nodo', 'lecturas_sensores', ['id_nodo'], unique=False, schema='agrismart'
    )
    op.create_index(
        'ix_agrismart_lecturas_registrado_en', 'lecturas_sensores', ['registrado_en'], unique=False, schema='agrismart'
    )
    op.create_index(
        'idx_lecturas_nodo_registrado', 'lecturas_sensores', ['id_nodo', 'registrado_en'], unique=False, schema='agrismart'
    )
    op.create_index(
        'idx_lecturas_nodo_medido', 'lecturas_sensores', ['id_nodo', 'medido_en'], unique=False, schema='agrismart'
    )
    op.create_index(
        'idx_lecturas_dedup_fcnt', 'lecturas_sensores', ['id_nodo', 'f_cnt'], unique=False, schema='agrismart'
    )

def downgrade() -> None:
    op.drop_table('lecturas_sensores', schema='agrismart')
    op.drop_table('nodos', schema='agrismart')
