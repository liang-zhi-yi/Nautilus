extends RefCounted

enum {QUALITY_ULTRA,QUALITY_HIGH,QUALITY_LOW}

const ORDER=[QUALITY_ULTRA,QUALITY_HIGH,QUALITY_LOW]

const NAME={
    QUALITY_ULTRA:"ULTRA",
    QUALITY_HIGH:"HIGH",
    QUALITY_LOW:"LOW",
}

const LABEL={
    QUALITY_ULTRA:"画质：极致（默认）",
    QUALITY_HIGH:"画质：高",
    QUALITY_LOW:"画质：性能（低分辨率）",
}

const CONFIG={
    QUALITY_ULTRA:{"ssr":true,"volumetric_fog":true,"taa":true,"shadows":true,"target_width":1600,"dof":true},
    QUALITY_HIGH:{"ssr":false,"volumetric_fog":true,"taa":true,"shadows":false,"target_width":1600,"dof":true},
    QUALITY_LOW:{"ssr":false,"volumetric_fog":false,"taa":false,"shadows":false,"target_width":960,"dof":false},
}
